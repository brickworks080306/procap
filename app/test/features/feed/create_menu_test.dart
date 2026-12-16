import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/features/bytes/bytes_repository.dart';

import '../../support/fake_bytes_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_image_picker.dart';
import '../../support/pump_app.dart';

/// Uploading from the gallery: from the + menu (a photo post or a byte) and from your spot in the Bytes row.
void main() {
  late FakeImagePicker picker;
  final realPicker = ImagePickerPlatform.instance;

  setUp(() => ImagePickerPlatform.instance = picker = FakeImagePicker(photo: samplePhoto));
  tearDown(() => ImagePickerPlatform.instance = realPicker);

  Future<void> tapInSheet(WidgetTester tester, String text) async {
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(text)).last);
    await tester.pumpAndSettle();
  }

  Future<void> pickFirstFrame(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Bubble'));
    await tester.pumpAndSettle();
  }

  testWidgets('+ then Photo post opens the composer with the chosen photos, ready to post', (tester) async {
    final feeds = FakeFeedRepository();
    picker.galleryCount = 3;
    await pumpProCapApp(tester, feeds: feeds);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Photo post');

    expect(picker.lastSource, ImageSource.gallery, reason: 'straight to the gallery, no second question');
    expect(find.byTooltip('Remove photo'), findsNWidgets(3));
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    expect(feeds.createdPhotos.single, hasLength(3));
  });

  testWidgets('+ then Camera opens the camera, then the composer', (tester) async {
    await pumpProCapApp(tester);
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Camera');

    expect(picker.lastSource, ImageSource.camera);
    expect(find.byTooltip('Remove photo'), findsOneWidget);
  });

  testWidgets('+ then Drop a byte uploads a gallery photo as a byte', (tester) async {
    final bytes = FakeBytesRepository();
    await pumpProCapApp(tester, bytes: bytes);
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Drop a byte');
    await tapInSheet(tester, 'Upload from gallery');
    await pickFirstFrame(tester);

    expect(picker.lastSource, ImageSource.gallery);
    expect(bytes.dropped.single.shape, ByteShape.blob);
    expect(find.text('Byte dropped. It disappears in 24 hours.'), findsOneWidget);
  });

  testWidgets('your spot in the Bytes row offers Upload from gallery', (tester) async {
    final bytes = FakeBytesRepository();
    await pumpProCapApp(tester, bytes: bytes);
    await openMessages(tester);
    await tester.tap(find.text('Drop a byte'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Upload from gallery');
    await pickFirstFrame(tester);

    expect(picker.lastSource, ImageSource.gallery);
    expect(bytes.dropped, hasLength(1));
  });

  testWidgets('several gallery photos drop as several bytes, then show under Your bytes', (tester) async {
    final bytes = FakeBytesRepository();
    picker.galleryCount = 3;
    await pumpProCapApp(tester, bytes: bytes);
    await openMessages(tester);
    expect(find.bySemanticsLabel(RegExp('^Your bytes')), findsNothing, reason: 'none live yet');

    await tester.tap(find.text('Drop a byte'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Upload from gallery');
    await pickFirstFrame(tester);

    expect(bytes.dropped, hasLength(3));
    expect(picker.lastMultiOptions?.limit, 10);
    expect(find.text('3 bytes dropped. They disappear in 24 hours.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Your bytes, 3 live'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Your bytes')), findsOneWidget);
    expect(find.text('23 hours left'), findsNWidgets(3));
  });

  testWidgets('the daily limit stops the rest, and the ones before it stay dropped', (tester) async {
    final bytes = FakeBytesRepository()..dailyLimit = 2;
    picker.galleryCount = 4;
    await pumpProCapApp(tester, bytes: bytes);
    await openMessages(tester);
    await tester.tap(find.text('Drop a byte'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Upload from gallery');
    await pickFirstFrame(tester);

    expect(bytes.dropped, hasLength(2));
    expect(find.bySemanticsLabel('Your bytes, 2 live'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the create menu meets touch-target, label and contrast guidelines in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final semantics = tester.ensureSemantics();
      await pumpProCapApp(tester);
      await tester.tap(find.byTooltip('Create'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Video tour. Show a property, 60 sec'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('each byte frame shows its name, and the frame picker meets the guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpProCapApp(tester, bytes: FakeBytesRepository());
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tapInSheet(tester, 'Drop a byte');
    await tapInSheet(tester, 'Upload from gallery');

    for (final name in ['Bubble', 'Star', 'Arch', 'Ticket', 'Burst']) {
      expect(find.descendant(of: find.byType(BottomSheet), matching: find.text(name)), findsOneWidget);
      expect(find.bySemanticsLabel(name), findsOneWidget);
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });
}
