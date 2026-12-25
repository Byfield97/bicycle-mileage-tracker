import 'dart:async';
import 'dart:io';

/// Zero-dependency OAuth 2.0 local loopback callback server built directly on
/// `dart:io`'s [HttpServer]. Listens on `http://localhost:<port>/callback`,
/// captures the `?code=` parameter, renders a friendly confirmation HTML page,
/// and shuts itself down cleanly.
class OAuthLoopbackSession {
  OAuthLoopbackSession._(this._server);

  final HttpServer _server;

  int get port => _server.port;

  String get redirectUri => 'http://localhost:${_server.port}/callback';

  static Future<OAuthLoopbackSession> start({int preferredPort = 0}) async {
    try {
      final server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        preferredPort,
      );
      return OAuthLoopbackSession._(server);
    } on SocketException {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      return OAuthLoopbackSession._(server);
    }
  }

  /// Waits for the browser redirect to `/callback` and returns the OAuth
  /// `code` query parameter. Always closes the underlying server when done.
  Future<String> waitForCode({
    required String providerName,
    Duration timeout = const Duration(minutes: 3),
  }) async {
    final completer = Completer<String>();
    late final StreamSubscription<HttpRequest> sub;

    sub = _server.listen((request) async {
      final uri = request.uri;
      if (uri.path != '/callback') {
        request.response
          ..statusCode = HttpStatus.notFound
          ..write('Not found');
        await request.response.close();
        return;
      }

      final error = uri.queryParameters['error'];
      final code = uri.queryParameters['code'];

      if (error != null && error.isNotEmpty) {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html
          ..write(_buildHtml(
            title: '$providerName Connection Cancelled',
            body: 'Authorization returned: $error. You can close this tab.',
            isError: true,
          ));
        await request.response.close();
        if (!completer.isCompleted) {
          completer.completeError(
            StateError('$providerName authorization failed: $error'),
          );
        }
        return;
      }

      if (code == null || code.isEmpty) {
        request.response
          ..statusCode = HttpStatus.badRequest
          ..headers.contentType = ContentType.html
          ..write(_buildHtml(
            title: 'Missing Authorization Code',
            body: 'No authorization code was received from $providerName.',
            isError: true,
          ));
        await request.response.close();
        return;
      }

      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..write(_buildHtml(
          title: 'Connected to $providerName',
          body:
              'Authorization complete! You can close this tab and return to Bicycle Mileage Tracker.',
          isError: false,
        ));
      await request.response.close();

      if (!completer.isCompleted) {
        completer.complete(code);
      }
    });

    try {
      return await completer.future.timeout(
        timeout,
        onTimeout: () => throw TimeoutException(
          'Timed out waiting for $providerName sign-in in browser.',
        ),
      );
    } finally {
      await sub.cancel();
      await close();
    }
  }

  Future<void> close() => _server.close(force: true);

  static String _buildHtml({
    required String title,
    required String body,
    required bool isError,
  }) {
    final accent = isError ? '#EF4444' : '#0F766E';
    return '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <title>$title</title>
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #0B1116;
      color: #F1F5F9;
      display: flex;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
      margin: 0;
    }
    .card {
      background: #131C24;
      border: 1px solid rgba(255,255,255,0.1);
      border-top: 4px solid $accent;
      border-radius: 16px;
      padding: 36px 40px;
      max-width: 440px;
      text-align: center;
      box-shadow: 0 20px 50px rgba(0,0,0,0.45);
    }
    h1 { font-size: 20px; margin: 0 0 10px; }
    p { color: #94A3B8; font-size: 14px; line-height: 1.5; margin: 0; }
  </style>
</head>
<body>
  <div class="card">
    <h1>$title</h1>
    <p>$body</p>
  </div>
</body>
</html>
''';
  }
}
