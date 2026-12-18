import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/features/business/business_repository.dart';
import 'package:procap/features/verification/verification_repository.dart';

import '../../support/fake_business_repository.dart';
import '../../support/fake_image_picker.dart';
import '../../support/pump_app.dart';

void main() {
  final realPicker = ImagePickerPlatform.instance;

  setUp(() => ImagePickerPlatform.instance = FakeImagePicker(photo: samplePhoto));
  tearDown(() => ImagePickerPlatform.instance = realPicker);

  Future<FakeBusinessRepository> openBusiness(WidgetTester tester, {BusinessApplication? latest}) async {
    final businesses = FakeBusinessRepository(latestApplication: latest);
    await pumpProCapApp(tester, businesses: businesses);
    await tapInSettings(tester, 'Business account');
    return businesses;
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

  Future<void> type(WidgetTester tester, String label, String text) async {
    await scrollTo(tester, field(label));
    await tester.enterText(field(label), text);
  }

  Future<void> send(WidgetTester tester) async {
    await scrollTo(tester, find.text('Send for review'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500)); // to the very end
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send for review').hitTestable());
    await tester.pumpAndSettle();
  }

  Future<void> fillEverything(WidgetTester tester) async {
    await type(tester, "Company's registered name", 'Aravali Homes Pvt Ltd');
    await scrollTo(tester, find.text('Your city'));
    await tester.tap(find.text('Your city'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jaipur').last);
    await tester.pumpAndSettle();
    await type(tester, 'GST number', '08abcde1234f1z5');
    await type(tester, 'RERA registration number', 'raj/p/2019/1234');
    await scrollTo(tester, find.text('Add photo'));
    await tester.ensureVisible(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    await type(tester, 'Registered office address', 'Plot 12, Tonk Road, Jaipur 302018');
    await type(tester, "Owner's name", 'Ravi Sharma');
    await type(tester, "Owner's mobile number", '9876543210');
    await type(tester, 'Email', 'ravi@aravali.in');
  }

  testWidgets('Settings offers a business account to register a company', (tester) async {
    await pumpProCapApp(tester);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Business account'), findsOneWidget);
    expect(find.text('Register your company'), findsOneWidget);
  });

  testWidgets('a company sends its details and RERA photo, then sees that they are being checked', (tester) async {
    final businesses = await openBusiness(tester);

    await fillEverything(tester);
    await send(tester);

    final sent = businesses.submitted.single;
    expect(sent.legalName, 'Aravali Homes Pvt Ltd');
    expect(sent.city, 'jaipur');
    expect(sent.gstNumber, '08ABCDE1234F1Z5', reason: 'typed in capitals, as GST numbers are');
    expect(sent.reraNumber, 'RAJ/P/2019/1234');
    expect(sent.reraDocument, samplePhoto);
    expect(sent.operatingAddress, isNull, reason: 'left empty, so not sent');
    expect(sent.ownerPhone, '9876543210');
    expect(find.text("Sent. We'll check and email you."), findsOneWidget);
    expect(find.text("We're checking your details. We'll email you and tell you here."), findsOneWidget);
    expect(find.text('Send for review'), findsNothing, reason: 'one application waits at a time');
  });

  testWidgets('Send on an empty form says what is missing under each box and sends nothing', (tester) async {
    final businesses = await openBusiness(tester);

    await send(tester);

    expect(businesses.submitted, isEmpty);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
    await tester.pumpAndSettle();
    expect(find.text('Fill this in'), findsWidgets, reason: 'shown under the company name at the top');
    expect(find.text('Check the GST number: 15 letters and numbers', skipOffstage: false), findsOneWidget);
    expect(find.text('Add a photo of your RERA registration', skipOffstage: false), findsOneWidget);
    expect(find.text('Enter a 10-digit mobile number'), findsOneWidget);
    expect(find.text('Check the email address'), findsOneWidget);
  });

  testWidgets('a mobile number that is not an Indian mobile number is refused before sending', (tester) async {
    final businesses = await openBusiness(tester);

    await fillEverything(tester);
    await type(tester, "Owner's mobile number", '1234567890');
    await send(tester);

    expect(businesses.submitted, isEmpty);
    expect(find.text('Enter a 10-digit mobile number'), findsOneWidget);
  });

  testWidgets('a GST number another company already uses gets a clear message', (tester) async {
    final businesses = await openBusiness(tester)..submitError = 'gst_already_registered';

    await fillEverything(tester);
    await send(tester);

    expect(find.text('This GST number already has a ProCap business account.'), findsOneWidget);
    expect(find.text('Send for review'), findsOneWidget, reason: 'they can fix it and try again');
    expect(businesses.submitted, isEmpty);
  });

  testWidgets('a verified company sees the dashboard link and can copy it', (tester) async {
    await openBusiness(tester,
        latest: const BusinessApplication(status: VerificationStatus.approved, legalName: 'Aravali Homes Pvt Ltd'));

    expect(find.text('Aravali Homes Pvt Ltd'), findsOneWidget);
    expect(find.textContaining('/company'), findsOneWidget);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      return null;
    });
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(find.text('Link copied'), findsOneWidget);
    expect(copied, endsWith('/company'));
    expect(find.text('Send for review'), findsNothing);
  });

  testWidgets('a rejected company sees why and can send again', (tester) async {
    await openBusiness(tester,
        latest: const BusinessApplication(
            status: VerificationStatus.rejected, legalName: 'Aravali Homes', rejectionReason: 'GST address does not match'));

    expect(find.text('Not approved: GST address does not match Fix it and send again.'), findsOneWidget);
    await scrollTo(tester, find.text('Send for review'));
    expect(find.text('Send for review'), findsOneWidget);
  });

  testWidgets('the business account screen passes tap-size, label and contrast checks', (tester) async {
    final handle = tester.ensureSemantics();
    await openBusiness(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
