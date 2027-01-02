import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The fingerprint of the app now live on the server: the ETags of the page and of the app code. A deploy can change
/// either one alone (the page's keyboard setting, say), and each ETag changes whenever its file does.
Future<String?> liveVersion() async {
  final etags = await Future.wait([_etag('index.html'), _etag('main.dart.js')]);
  return etags.contains(null) ? null : etags.join('|');
}

Future<String?> _etag(String file) async {
  try {
    final response = await web.window.fetch(file.toJS, web.RequestInit(method: 'HEAD', cache: 'no-store')).toDart;
    return response.ok ? response.headers.get('etag') : null;
  } catch (_) {
    return null; // Offline: try again at the next check.
  }
}

void reloadApp() => web.window.location.reload();
