import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/decode_width.dart';

void main() {
  Future<BuildContext> contextAt(WidgetTester tester, double pixelRatio) async {
    late BuildContext captured;
    await tester.pumpWidget(MediaQuery(
      data: MediaQueryData(devicePixelRatio: pixelRatio),
      child: Builder(builder: (context) {
        captured = context;
        return const SizedBox();
      }),
    ));
    return captured;
  }

  testWidgets('a photo is decoded at its on-screen width times the screen density, rounded up', (tester) async {
    final context = await contextAt(tester, 2.75);
    expect(decodeWidth(context, 100), 275);
    expect(decodeWidth(context, 56.1), 155);
  });

  testWidgets('a cover photo of unknown shape gets enough width for a 16:9 photo filling the box', (tester) async {
    final context = await contextAt(tester, 2);
    expect(coverDecodeWidth(context, const Size(56, 56)), 200, reason: 'a square: 56 x 16/9 = 99.6 points, 2x density');
    expect(coverDecodeWidth(context, const Size(400, 100)), 800, reason: 'already wider than 16:9: the box width');
  });
}
