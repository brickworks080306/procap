import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the web page shrinks above the phone keyboard, so comment and chat boxes are never hidden behind it', () {
    final page = File('web/index.html').readAsStringSync();
    expect(page, contains('interactive-widget=resizes-content'));
  });
}
