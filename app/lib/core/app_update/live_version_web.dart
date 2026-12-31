import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The fingerprint of the app now live on the server: main.dart.js's ETag, which changes with every deploy.
Future<String?> liveVersion() async {
  try {
    final response = await web.window
        .fetch('main.dart.js'.toJS, web.RequestInit(method: 'HEAD', cache: 'no-store'))
        .toDart;
    return response.ok ? response.headers.get('etag') : null;
  } catch (_) {
    return null; // Offline: try again at the next check.
  }
}

void reloadApp() => web.window.location.reload();
