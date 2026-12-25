import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'strava_api_service.dart';

class RwgpsApiStatus {
  const RwgpsApiStatus({
    required this.hasApiKey,
    required this.isConnected,
    this.userLabel,
    this.lastSyncedAt,
    this.lookbackDays = 90,
  });

  final bool hasApiKey;
  final bool isConnected;
  final String? userLabel;
  final DateTime? lastSyncedAt;
  final int lookbackDays;
}

class _RwgpsAuthBundle {
  const _RwgpsAuthBundle({
    required this.authToken,
    this.userLabel,
  });

  final String authToken;
  final String? userLabel;

  Map<String, dynamic> toJson() => {
        'auth_token': authToken,
        'user_label': userLabel,
      };

  static _RwgpsAuthBundle? fromJson(Map<String, dynamic> m) {
    final token = (m['auth_token'] as String?)?.trim();
    if (token == null || token.isEmpty) return null;
    return _RwgpsAuthBundle(
      authToken: token,
      userLabel: m['user_label'] as String?,
    );
  }
}

/// Zero-new-dependency Ride with GPS (RWGPS) API v1 client using `http`.
/// Supports either pasting an `API Key` + `Auth Token` directly or performing a
/// one-time email/password exchange via `POST /api/v1/auth_tokens.json` (only
/// the returned `auth_token` is stored locally — never the password).
class RwgpsApiService {
  RwgpsApiService({
    this.httpClient,
    Future<Directory> Function()? baseDirProvider,
  }) : _baseDirProvider = baseDirProvider ?? getApplicationSupportDirectory;

  final http.Client? httpClient;
  final Future<Directory> Function() _baseDirProvider;

  static const String _prefApiKeyKey = 'rwgps_api_key';
  static const String _prefLastSyncEpochKey = 'rwgps_api_last_sync_epoch';
  static const String _prefLookbackDaysKey = 'rwgps_api_lookback_days';

  static const String _apiBase = 'https://ridewithgps.com/api/v1';

  Future<File> _authFile() async {
    final dir = await _baseDirProvider();
    return File(p.join(dir.path, 'rwgps_auth.json'));
  }

  Future<RwgpsApiStatus> getStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString(_prefApiKeyKey)?.trim() ?? '';
    final lastEpoch = prefs.getInt(_prefLastSyncEpochKey);
    final lookbackDays = prefs.getInt(_prefLookbackDaysKey) ?? 90;
    final auth = await _loadAuth();

    return RwgpsApiStatus(
      hasApiKey: apiKey.isNotEmpty,
      isConnected: apiKey.isNotEmpty && auth != null,
      userLabel: auth?.userLabel,
      lastSyncedAt: lastEpoch == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastEpoch * 1000, isUtc: true),
      lookbackDays: lookbackDays,
    );
  }

  Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefApiKeyKey)?.trim() ?? '';
  }

  Future<void> setLookbackDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefLookbackDaysKey, days);
  }

  /// Saves an `API Key` + pre-generated `Auth Token` directly.
  Future<void> connectWithToken({
    required String apiKey,
    required String authToken,
    String? userLabel,
  }) async {
    final cleanKey = apiKey.trim();
    final cleanToken = authToken.trim();
    if (cleanKey.isEmpty || cleanToken.isEmpty) {
      throw ArgumentError('Both API Key and Auth Token are required.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefApiKeyKey, cleanKey);
    await _saveAuth(
      _RwgpsAuthBundle(authToken: cleanToken, userLabel: userLabel?.trim()),
    );
  }

  /// Exchanges RWGPS email + password once for an `auth_token` via
  /// `POST /api/v1/auth_tokens.json`. The password is never persisted.
  Future<void> connectWithCredentials({
    required String apiKey,
    required String email,
    required String password,
  }) async {
    final cleanKey = apiKey.trim();
    final cleanEmail = email.trim();
    if (cleanKey.isEmpty || cleanEmail.isEmpty || password.isEmpty) {
      throw ArgumentError('API Key, email, and password are required.');
    }

    final client = httpClient ?? http.Client();
    final ownsClient = httpClient == null;
    try {
      final resp = await client.post(
        Uri.parse('$_apiBase/auth_tokens.json'),
        headers: {
          'x-rwgps-api-key': cleanKey,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'user': {
            'email': cleanEmail,
            'password': password,
          },
        }),
      );

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw HttpException(
          'Ride with GPS sign-in failed (${resp.statusCode}): ${resp.body}',
        );
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final tokenObj = (data['auth_token'] is Map<String, dynamic>)
          ? data['auth_token'] as Map<String, dynamic>
          : data;
      final token = (tokenObj['auth_token'] as String?) ??
          (data['auth_token'] as String?) ??
          (data['token'] as String?);
      if (token == null || token.trim().isEmpty) {
        throw const FormatException(
          'Ride with GPS response did not include an auth_token.',
        );
      }

      final user = (tokenObj['user'] as Map<String, dynamic>?) ??
          (data['user'] as Map<String, dynamic>?);
      final name = (user?['name'] as String?)?.trim();

      await connectWithToken(
        apiKey: cleanKey,
        authToken: token,
        userLabel: (name != null && name.isNotEmpty) ? name : cleanEmail,
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<void> disconnect() async {
    final file = await _authFile();
    if (await file.exists()) {
      await file.delete();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefLastSyncEpochKey);
  }

  /// Fetches cycling trips from `GET /api/v1/trips.json`, stopping pagination
  /// once trips fall earlier than the cutoff date.
  Future<List<ExternalRideRecord>> fetchNewCyclingRides({
    bool forceFullLookback = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString(_prefApiKeyKey)?.trim() ?? '';
    final auth = await _loadAuth();
    if (apiKey.isEmpty || auth == null) {
      throw StateError('Ride with GPS is not connected.');
    }

    final lastEpoch =
        forceFullLookback ? null : prefs.getInt(_prefLastSyncEpochKey);
    final lookbackDays = prefs.getInt(_prefLookbackDaysKey) ?? 90;

    DateTime? cutoffUtc;
    if (lastEpoch != null) {
      cutoffUtc = DateTime.fromMillisecondsSinceEpoch(
        (lastEpoch - 86400) * 1000,
        isUtc: true,
      );
    } else if (lookbackDays > 0) {
      cutoffUtc = DateTime.now().toUtc().subtract(Duration(days: lookbackDays));
    }

    final client = httpClient ?? http.Client();
    final ownsClient = httpClient == null;
    final records = <ExternalRideRecord>[];

    try {
      const pageSize = 100;
      for (var page = 1; page <= 25; page++) {
        final uri = Uri.parse('$_apiBase/trips.json').replace(
          queryParameters: {
            'page': '$page',
            'page_size': '$pageSize',
          },
        );
        final resp = await client.get(
          uri,
          headers: {
            'x-rwgps-api-key': apiKey,
            'x-rwgps-auth-token': auth.authToken,
            'Accept': 'application/json',
          },
        );
        if (resp.statusCode != 200) {
          throw HttpException(
            'Ride with GPS trips request failed (${resp.statusCode}): ${resp.body}',
          );
        }

        final decoded = jsonDecode(resp.body);
        final List<dynamic> trips;
        if (decoded is Map<String, dynamic>) {
          trips = (decoded['trips'] as List<dynamic>?) ??
              (decoded['results'] as List<dynamic>?) ??
              const [];
        } else if (decoded is List<dynamic>) {
          trips = decoded;
        } else {
          break;
        }

        if (trips.isEmpty) break;

        var reachedCutoff = false;
        for (final item in trips) {
          if (item is! Map<String, dynamic>) continue;
          final rawType = (item['activity_type'] as String?)?.trim() ?? '';
          if (!_isCyclingActivityType(rawType)) continue;

          final id = item['id']?.toString();
          final dateStr = (item['departed_at'] as String?) ??
              (item['created_at'] as String?);
          final distance = (item['distance'] as num?)?.toDouble();
          if (id == null || dateStr == null || distance == null || distance < 0) {
            continue;
          }

          final parsedDate = DateTime.tryParse(dateStr);
          if (parsedDate == null) continue;

          if (cutoffUtc != null && parsedDate.toUtc().isBefore(cutoffUtc)) {
            reachedCutoff = true;
            continue;
          }

          final gear = item['gear'] as Map<String, dynamic>?;
          final gearId = item['gear_id']?.toString() ?? gear?['id']?.toString();
          final gearName = _extractGearName(gear);

          records.add(
            ExternalRideRecord(
              externalId: 'rwgps:$id',
              source: 'rwgps',
              name: ((item['name'] as String?) ?? 'RWGPS Ride').trim(),
              activityType: _formatActivityType(rawType),
              rideDate: parsedDate.isUtc ? parsedDate.toLocal() : parsedDate,
              distanceMeters: distance,
              movingTimeSeconds: (item['moving_time'] as num?)?.round() ??
                  (item['duration'] as num?)?.round(),
              elevationGainMeters:
                  (item['elevation_gain'] as num?)?.toDouble(),
              gearId: gearId == null ? null : 'rwgps:$gearId',
              gearName: gearName,
              notes: ((item['description'] as String?) ?? '').trim(),
            ),
          );
        }

        if (reachedCutoff || trips.length < pageSize) break;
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

  static bool _isCyclingActivityType(String raw) {
    final lower = raw.trim().toLowerCase();
    // RWGPS trips without an activity_type default to cycling on Ride with GPS.
    if (lower.isEmpty) return true;
    return lower.startsWith('cycling') ||
        lower.contains('bike') ||
        lower.contains('ride');
  }

  static String _formatActivityType(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.contains('gravel')) return 'Gravel Ride';
    if (lower.contains('mountain') || lower.contains('mtb')) {
      return 'Mountain Bike Ride';
    }
    if (lower.contains('e-bike') || lower.contains('ebike')) {
      return 'E-Bike Ride';
    }
    if (lower.contains('indoor') || lower.contains('virtual')) {
      return 'Virtual Ride';
    }
    return 'Ride';
  }

  static String? _extractGearName(Map<String, dynamic>? gear) {
    if (gear == null) return null;
    final name = (gear['name'] as String?)?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final make = (gear['make'] as String?)?.trim() ?? '';
    final model = (gear['model'] as String?)?.trim() ?? '';
    final makeModel = '$make $model'.trim();
    if (makeModel.isNotEmpty) return makeModel;
    final desc = (gear['description'] as String?)?.trim() ?? '';
    return desc.isEmpty ? null : desc;
  }

  Future<void> _saveAuth(_RwgpsAuthBundle bundle) async {
    final file = await _authFile();
    await file.writeAsString(jsonEncode(bundle.toJson()), flush: true);
  }

  Future<_RwgpsAuthBundle?> _loadAuth() async {
    final file = await _authFile();
    if (!await file.exists()) return null;
    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return _RwgpsAuthBundle.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
