import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/services/strava_csv_parser.dart';
import 'oauth_loopback.dart';

/// Normalized ride returned by an external API provider (Strava or RWGPS).
class ExternalRideRecord {
  const ExternalRideRecord({
    required this.externalId,
    required this.source,
    required this.name,
    required this.activityType,
    required this.rideDate,
    required this.distanceMeters,
    this.movingTimeSeconds,
    this.elevationGainMeters,
    this.gearId,
    this.gearName,
    this.notes = '',
  });

  final String externalId;
  final String source; // 'strava' or 'rwgps'
  final String name;
  final String activityType;
  final DateTime rideDate;
  final double distanceMeters;
  final int? movingTimeSeconds;
  final double? elevationGainMeters;
  final String? gearId;
  final String? gearName;
  final String notes;
}

class StravaApiStatus {
  const StravaApiStatus({
    required this.hasCredentials,
    required this.isConnected,
    this.athleteName,
    this.lastSyncedAt,
    this.lookbackDays = 90,
  });

  final bool hasCredentials;
  final bool isConnected;
  final String? athleteName;
  final DateTime? lastSyncedAt;

  /// Initial lookback window in days (`0` = all history).
  final int lookbackDays;
}

class _StravaTokenBundle {
  const _StravaTokenBundle({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAtEpochSeconds,
    this.athleteName,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresAtEpochSeconds;
  final String? athleteName;

  bool get isExpired =>
      DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 >=
      (expiresAtEpochSeconds - 60);

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at': expiresAtEpochSeconds,
        'athlete_name': athleteName,
      };

  static _StravaTokenBundle? fromJson(Map<String, dynamic> m) {
    final access = m['access_token'] as String?;
    final refresh = m['refresh_token'] as String?;
    final expires = (m['expires_at'] as num?)?.toInt();
    if (access == null || refresh == null || expires == null) return null;
    return _StravaTokenBundle(
      accessToken: access,
      refreshToken: refresh,
      expiresAtEpochSeconds: expires,
      athleteName: m['athlete_name'] as String?,
    );
  }
}

/// Zero-new-dependency Strava API v3 client using `http`, `url_launcher`, and
/// `dart:io` [OAuthLoopbackSession].
class StravaApiService {
  StravaApiService({
    this.httpClient,
    Future<Directory> Function()? baseDirProvider,
  }) : _baseDirProvider = baseDirProvider ?? getApplicationSupportDirectory;

  final http.Client? httpClient;
  final Future<Directory> Function() _baseDirProvider;

  static const String _prefClientIdKey = 'strava_api_client_id';
  static const String _prefClientSecretKey = 'strava_api_client_secret';
  static const String _prefLastSyncEpochKey = 'strava_api_last_sync_epoch';
  static const String _prefLookbackDaysKey = 'strava_api_lookback_days';
  static const String _prefGearCacheKey = 'strava_api_gear_name_cache';

  static final Uri _tokenUri = Uri.parse('https://www.strava.com/oauth/token');
  static const String _apiBase = 'https://www.strava.com/api/v3';

  Future<File> _tokensFile() async {
    final dir = await _baseDirProvider();
    return File(p.join(dir.path, 'strava_oauth_tokens.json'));
  }

  Future<StravaApiStatus> getStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final clientId = prefs.getString(_prefClientIdKey)?.trim() ?? '';
    final clientSecret = prefs.getString(_prefClientSecretKey)?.trim() ?? '';
    final lastEpoch = prefs.getInt(_prefLastSyncEpochKey);
    final lookbackDays = prefs.getInt(_prefLookbackDaysKey) ?? 90;

    final bundle = await _loadTokens();
    return StravaApiStatus(
      hasCredentials: clientId.isNotEmpty && clientSecret.isNotEmpty,
      isConnected:
          clientId.isNotEmpty && clientSecret.isNotEmpty && bundle != null,
      athleteName: bundle?.athleteName,
      lastSyncedAt: lastEpoch == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastEpoch * 1000, isUtc: true),
      lookbackDays: lookbackDays,
    );
  }

  Future<(String clientId, String clientSecret)> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      prefs.getString(_prefClientIdKey)?.trim() ?? '',
      prefs.getString(_prefClientSecretKey)?.trim() ?? '',
    );
  }

  Future<void> saveCredentials({
    required String clientId,
    required String clientSecret,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefClientIdKey, clientId.trim());
    await prefs.setString(_prefClientSecretKey, clientSecret.trim());
  }

  Future<void> setLookbackDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefLookbackDaysKey, days);
  }

  /// Launches the user's browser for Strava OAuth 2.0 consent using a local
  /// loopback callback on `http://localhost:<port>/callback`, exchanges the
  /// code for tokens, and stores them locally.
  Future<void> connectWithBrowser() async {
    final (clientId, clientSecret) = await getCredentials();
    if (clientId.isEmpty || clientSecret.isEmpty) {
      throw StateError(
        'Enter your Strava API Client ID and Client Secret first.',
      );
    }

    final loopback = await OAuthLoopbackSession.start(preferredPort: 8765);
    final authUri = Uri.https('www.strava.com', '/oauth/authorize', {
      'client_id': clientId,
      'response_type': 'code',
      'redirect_uri': loopback.redirectUri,
      'approval_prompt': 'auto',
      'scope': 'read,activity:read_all',
    });

    final launched = await launchUrl(
      authUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      await loopback.close();
      throw StateError('Could not open browser for Strava authorization.');
    }

    final code = await loopback.waitForCode(providerName: 'Strava');
    await _exchangeAuthorizationCode(
      clientId: clientId,
      clientSecret: clientSecret,
      code: code,
    );
  }

  Future<void> disconnect() async {
    final file = await _tokensFile();
    if (await file.exists()) {
      await file.delete();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefLastSyncEpochKey);
  }

  Future<void> _exchangeAuthorizationCode({
    required String clientId,
    required String clientSecret,
    required String code,
  }) async {
    final client = httpClient ?? http.Client();
    final ownsClient = httpClient == null;
    try {
      final resp = await client.post(
        _tokenUri,
        body: {
          'client_id': clientId,
          'client_secret': clientSecret,
          'code': code,
          'grant_type': 'authorization_code',
        },
      );
      if (resp.statusCode != 200) {
        throw HttpException(
          'Strava token exchange failed (${resp.statusCode}): ${resp.body}',
        );
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final athlete = data['athlete'] as Map<String, dynamic>?;
      final first = (athlete?['firstname'] as String?)?.trim() ?? '';
      final last = (athlete?['lastname'] as String?)?.trim() ?? '';
      final athleteName = '$first $last'.trim();

      final bundle = _StravaTokenBundle(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
        expiresAtEpochSeconds: (data['expires_at'] as num).toInt(),
        athleteName: athleteName.isEmpty ? null : athleteName,
      );
      await _saveTokens(bundle);
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<String> _getValidAccessToken(http.Client client) async {
    final (clientId, clientSecret) = await getCredentials();
    final current = await _loadTokens();
    if (clientId.isEmpty || clientSecret.isEmpty || current == null) {
      throw StateError('Strava is not connected.');
    }

    if (!current.isExpired) {
      return current.accessToken;
    }

    final resp = await client.post(
      _tokenUri,
      body: {
        'client_id': clientId,
        'client_secret': clientSecret,
        'grant_type': 'refresh_token',
        'refresh_token': current.refreshToken,
      },
    );
    if (resp.statusCode != 200) {
      throw HttpException(
        'Strava token refresh failed (${resp.statusCode}): ${resp.body}',
      );
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final refreshed = _StravaTokenBundle(
      accessToken: data['access_token'] as String,
      // Always persist Strava's rotated refresh_token!
      refreshToken: (data['refresh_token'] as String?) ?? current.refreshToken,
      expiresAtEpochSeconds: (data['expires_at'] as num).toInt(),
      athleteName: current.athleteName,
    );
    await _saveTokens(refreshed);
    return refreshed.accessToken;
  }

  /// Fetches cycling activities since the last sync (or initial lookback window
  /// on first run), resolving any new `gear_id` values via `/api/v3/gear/{id}`.
  Future<List<ExternalRideRecord>> fetchNewCyclingRides({
    bool forceFullLookback = false,
  }) async {
    final client = httpClient ?? http.Client();
    final ownsClient = httpClient == null;
    try {
      final token = await _getValidAccessToken(client);
      final prefs = await SharedPreferences.getInstance();
      final lastEpoch =
          forceFullLookback ? null : prefs.getInt(_prefLastSyncEpochKey);
      final lookbackDays = prefs.getInt(_prefLookbackDaysKey) ?? 90;

      int? afterEpoch;
      if (lastEpoch != null) {
        // 1-day safety overlap; unique Strava Activity ID deduplicates cleanly.
        afterEpoch = lastEpoch - 86400;
      } else if (lookbackDays > 0) {
        afterEpoch = DateTime.now()
                .toUtc()
                .subtract(Duration(days: lookbackDays))
                .millisecondsSinceEpoch ~/
            1000;
      }

      final gearCache = _loadGearCache(prefs);
      var gearCacheDirty = false;
      final records = <ExternalRideRecord>[];

      const perPage = 100;
      for (var page = 1; page <= 25; page++) {
        final query = <String, String>{
          'per_page': '$perPage',
          'page': '$page',
          if (afterEpoch != null && afterEpoch > 0) 'after': '$afterEpoch',
        };
        final uri = Uri.parse('$_apiBase/athlete/activities')
            .replace(queryParameters: query);

        final resp = await client.get(
          uri,
          headers: {'Authorization': 'Bearer $token'},
        );
        if (resp.statusCode != 200) {
          throw HttpException(
            'Strava activities request failed (${resp.statusCode}): ${resp.body}',
          );
        }

        final list = jsonDecode(resp.body) as List<dynamic>;
        if (list.isEmpty) break;

        for (final item in list) {
          final m = item as Map<String, dynamic>;
          final rawSportType =
              (m['sport_type'] as String?) ?? (m['type'] as String?) ?? '';
          if (!_isCyclingSportType(rawSportType)) continue;

          final id = m['id']?.toString();
          final dateStr =
              (m['start_date_local'] as String?) ?? (m['start_date'] as String?);
          final distance = (m['distance'] as num?)?.toDouble();
          if (id == null || dateStr == null || distance == null || distance < 0) {
            continue;
          }

          final parsedDate = DateTime.tryParse(dateStr);
          if (parsedDate == null) continue;

          final gearId = (m['gear_id'] as String?)?.trim();
          String? gearName;
          if (gearId != null && gearId.isNotEmpty) {
            gearName = gearCache[gearId];
            if (gearName == null) {
              gearName = await _fetchGearName(client, token, gearId);
              if (gearName != null && gearName.isNotEmpty) {
                gearCache[gearId] = gearName;
                gearCacheDirty = true;
              }
            }
          }

          records.add(
            ExternalRideRecord(
              externalId: id,
              source: 'strava',
              name: ((m['name'] as String?) ?? 'Strava Ride').trim(),
              activityType: _formatSportType(rawSportType),
              rideDate: parsedDate.isUtc ? parsedDate.toLocal() : parsedDate,
              distanceMeters: distance,
              movingTimeSeconds: (m['moving_time'] as num?)?.round(),
              elevationGainMeters:
                  (m['total_elevation_gain'] as num?)?.toDouble(),
              gearId: gearId,
              gearName: gearName,
            ),
          );
        }

        if (list.length < perPage) break;
      }

      if (gearCacheDirty) {
        await prefs.setString(_prefGearCacheKey, jsonEncode(gearCache));
      }

      await prefs.setInt(
        _prefLastSyncEpochKey,
        DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000,
      );

      return records;
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<String?> _fetchGearName(
    http.Client client,
    String token,
    String gearId,
  ) async {
    try {
      final uri = Uri.parse('$_apiBase/gear/$gearId');
      final resp = await client.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final name = (data['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) return name;
      final brand = (data['brand_name'] as String?)?.trim() ?? '';
      final model = (data['model_name'] as String?)?.trim() ?? '';
      final combined = '$brand $model'.trim();
      return combined.isEmpty ? null : combined;
    } catch (_) {
      return null;
    }
  }

  static bool _isCyclingSportType(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    if (StravaCsvParser.cyclingActivityTypes.contains(normalized)) return true;
    return normalized.contains('ride') ||
        normalized.contains('cycling') ||
        normalized == 'handcycle' ||
        normalized == 'velomobile';
  }

  static String _formatSportType(String raw) {
    switch (raw.trim()) {
      case 'MountainBikeRide':
        return 'Mountain Bike Ride';
      case 'GravelRide':
        return 'Gravel Ride';
      case 'VirtualRide':
        return 'Virtual Ride';
      case 'EBikeRide':
        return 'E-Bike Ride';
      case 'EMountainBikeRide':
        return 'E-Mountain Bike Ride';
      default:
        return raw.trim().isEmpty ? 'Ride' : raw.trim();
    }
  }

  Map<String, String> _loadGearCache(SharedPreferences prefs) {
    final raw = prefs.getString(_prefGearCacheKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveTokens(_StravaTokenBundle bundle) async {
    final file = await _tokensFile();
    await file.writeAsString(jsonEncode(bundle.toJson()), flush: true);
  }

  Future<_StravaTokenBundle?> _loadTokens() async {
    final file = await _tokensFile();
    if (!await file.exists()) return null;
    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return _StravaTokenBundle.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
