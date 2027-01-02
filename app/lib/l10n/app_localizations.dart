import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'ProCap'**
  String get appName;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get tabLearn;

  /// No description provided for @tabPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get tabPlay;

  /// No description provided for @tabChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get tabChat;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// Settings heading for choosing light or dark colours.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Follow the phone's light or dark setting.
  ///
  /// In en, this message translates to:
  /// **'Phone setting'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will send a 6-digit code by SMS.'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneLabel;

  /// No description provided for @getCode.
  ///
  /// In en, this message translates to:
  /// **'Get code'**
  String get getCode;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get codeTitle;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent by SMS to {phone}'**
  String codeSentTo(String phone);

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Send the code again'**
  String get resendCode;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Send again in {seconds} seconds'**
  String resendIn(int seconds);

  /// No description provided for @codeSentAgain.
  ///
  /// In en, this message translates to:
  /// **'New code sent'**
  String get codeSentAgain;

  /// No description provided for @errorWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Check the SMS and try again.'**
  String get errorWrongCode;

  /// No description provided for @errorTooManyTries.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a few minutes and try again.'**
  String get errorTooManyTries;

  /// No description provided for @errorAccountClosed.
  ///
  /// In en, this message translates to:
  /// **'This account was closed because it broke the ProCap rules three times.'**
  String get errorAccountClosed;

  /// No description provided for @errorNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet. Check your connection and try again.'**
  String get errorNoInternet;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t go through. Try again in a minute.'**
  String get errorGeneric;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Getting your profile ready'**
  String get starting;

  /// No description provided for @profileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'We could not load your profile.'**
  String get profileUnavailable;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about you'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Other associates and companies will see this.'**
  String get onboardingSubtitle;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Upload from gallery'**
  String get choosePhoto;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get fullNameLabel;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'Your city'**
  String get cityLabel;

  /// No description provided for @companyLabel.
  ///
  /// In en, this message translates to:
  /// **'Company (optional)'**
  String get companyLabel;

  /// No description provided for @confirmAdult.
  ///
  /// In en, this message translates to:
  /// **'I am 18 years or older'**
  String get confirmAdult;

  /// No description provided for @demographicsTitle.
  ///
  /// In en, this message translates to:
  /// **'Age and gender (optional)'**
  String get demographicsTitle;

  /// No description provided for @demographicsReason.
  ///
  /// In en, this message translates to:
  /// **'Helps us show you posts that people like you enjoy, until ProCap learns what you like. Only you can see this.'**
  String get demographicsReason;

  /// No description provided for @ageRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageRangeLabel;

  /// No description provided for @genderLabel.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get genderLabel;

  /// No description provided for @genderWoman.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderWoman;

  /// No description provided for @genderMan.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMan;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @photoNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This photo type is not supported. Please choose another photo.'**
  String get photoNotSupported;

  /// No description provided for @cityJaipur.
  ///
  /// In en, this message translates to:
  /// **'Jaipur'**
  String get cityJaipur;

  /// No description provided for @cityJodhpur.
  ///
  /// In en, this message translates to:
  /// **'Jodhpur'**
  String get cityJodhpur;

  /// No description provided for @cityUdaipur.
  ///
  /// In en, this message translates to:
  /// **'Udaipur'**
  String get cityUdaipur;

  /// No description provided for @cityKota.
  ///
  /// In en, this message translates to:
  /// **'Kota'**
  String get cityKota;

  /// No description provided for @cityAjmer.
  ///
  /// In en, this message translates to:
  /// **'Ajmer'**
  String get cityAjmer;

  /// No description provided for @cityBhiwadi.
  ///
  /// In en, this message translates to:
  /// **'Bhiwadi'**
  String get cityBhiwadi;

  /// No description provided for @cityOther.
  ///
  /// In en, this message translates to:
  /// **'Another city'**
  String get cityOther;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your privacy'**
  String get privacyTitle;

  /// No description provided for @privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'You decide how ProCap uses your information. You can change this any time in Profile.'**
  String get privacyIntro;

  /// No description provided for @consentCoreTitle.
  ///
  /// In en, this message translates to:
  /// **'I agree to ProCap keeping my profile and activity to run the app'**
  String get consentCoreTitle;

  /// No description provided for @consentCoreDetail.
  ///
  /// In en, this message translates to:
  /// **'Needed to use ProCap: your profile, teams, points and rank. Your phone number is only for signing in and is never shown to anyone unless you choose.'**
  String get consentCoreDetail;

  /// No description provided for @privacyChoicesHeading.
  ///
  /// In en, this message translates to:
  /// **'You choose'**
  String get privacyChoicesHeading;

  /// No description provided for @consentPersonalisedFeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Show me posts I will like'**
  String get consentPersonalisedFeedTitle;

  /// No description provided for @consentPersonalisedFeedDetail.
  ///
  /// In en, this message translates to:
  /// **'Uses what you watch, like and search, and sometimes where you tap, to improve the app. If off, you see the newest posts.'**
  String get consentPersonalisedFeedDetail;

  /// No description provided for @consentAdTargetingTitle.
  ///
  /// In en, this message translates to:
  /// **'Show ads that match my interests'**
  String get consentAdTargetingTitle;

  /// No description provided for @consentAdTargetingDetail.
  ///
  /// In en, this message translates to:
  /// **'Uses your interests, city and rank. If off, you still see ads, but not chosen for you.'**
  String get consentAdTargetingDetail;

  /// No description provided for @consentLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Show my area to my friends'**
  String get consentLocationTitle;

  /// No description provided for @consentLocationDetail.
  ///
  /// In en, this message translates to:
  /// **'Friends are people you follow who follow you back. They see only your area, never your exact place, and only when you open the app.'**
  String get consentLocationDetail;

  /// No description provided for @consentChatAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Let ProCap understand chat topics'**
  String get consentChatAnalysisTitle;

  /// No description provided for @consentChatAnalysisDetail.
  ///
  /// In en, this message translates to:
  /// **'A computer looks for topics. No person reads your chats, and companies never see them.'**
  String get consentChatAnalysisDetail;

  /// No description provided for @consentRecruiterVisibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Let companies find me for work'**
  String get consentRecruiterVisibilityTitle;

  /// No description provided for @consentRecruiterVisibilityDetail.
  ///
  /// In en, this message translates to:
  /// **'Companies see your profile, rank and certificates, never your phone number.'**
  String get consentRecruiterVisibilityDetail;

  /// No description provided for @privacyChoices.
  ///
  /// In en, this message translates to:
  /// **'Privacy choices'**
  String get privacyChoices;

  /// No description provided for @privacyCoreNote.
  ///
  /// In en, this message translates to:
  /// **'To stop ProCap keeping your profile, delete your account.'**
  String get privacyCoreNote;

  /// No description provided for @choiceNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your choice was not saved. Please try again.'**
  String get choiceNotSaved;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @settingsHeading.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsHeading;

  /// No description provided for @skillsLabel.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get skillsLabel;

  /// No description provided for @addSkillLabel.
  ///
  /// In en, this message translates to:
  /// **'Add a skill'**
  String get addSkillLabel;

  /// No description provided for @addSkill.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addSkill;

  /// No description provided for @removeSkill.
  ///
  /// In en, this message translates to:
  /// **'Remove {skill}'**
  String removeSkill(String skill);

  /// No description provided for @skillsLimit.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 10 skills.'**
  String get skillsLimit;

  /// No description provided for @educationLabel.
  ///
  /// In en, this message translates to:
  /// **'Education (optional)'**
  String get educationLabel;

  /// No description provided for @experienceLabel.
  ///
  /// In en, this message translates to:
  /// **'Years in real estate (optional)'**
  String get experienceLabel;

  /// No description provided for @experienceYears.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =0{New to real estate} =1{1 year in real estate} other{{years} years in real estate}}'**
  String experienceYears(int years);

  /// No description provided for @educationValue.
  ///
  /// In en, this message translates to:
  /// **'Studied: {education}'**
  String educationValue(String education);

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @profileNotFound.
  ///
  /// In en, this message translates to:
  /// **'This profile is not available.'**
  String get profileNotFound;

  /// No description provided for @getVerified.
  ///
  /// In en, this message translates to:
  /// **'Get verified'**
  String get getVerified;

  /// No description provided for @verifyIntro.
  ///
  /// In en, this message translates to:
  /// **'Add your RERA registration so companies and associates can trust your profile. The verified tick appears once our team has checked it.'**
  String get verifyIntro;

  /// No description provided for @reraNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'RERA registration number'**
  String get reraNumberLabel;

  /// No description provided for @reraNumberHint.
  ///
  /// In en, this message translates to:
  /// **'For example RAJ/A/2019/1234'**
  String get reraNumberHint;

  /// No description provided for @certificatePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of your RERA certificate'**
  String get certificatePhoto;

  /// No description provided for @addCertificatePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add certificate photo'**
  String get addCertificatePhoto;

  /// No description provided for @sendForReview.
  ///
  /// In en, this message translates to:
  /// **'Send for review'**
  String get sendForReview;

  /// No description provided for @verificationNone.
  ///
  /// In en, this message translates to:
  /// **'Add your RERA number to get the verified tick'**
  String get verificationNone;

  /// No description provided for @verificationPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for review. We check within 2 working days.'**
  String get verificationPending;

  /// No description provided for @verificationApproved.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verificationApproved;

  /// No description provided for @reraVerified.
  ///
  /// In en, this message translates to:
  /// **'RERA verified'**
  String get reraVerified;

  /// No description provided for @verificationRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved: {reason}'**
  String verificationRejected(String reason);

  /// No description provided for @verificationTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Fix it and send again.'**
  String get verificationTryAgain;

  /// No description provided for @verificationSent.
  ///
  /// In en, this message translates to:
  /// **'Sent for review'**
  String get verificationSent;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// Main button on the Home feed and title of the screen for writing a post.
  ///
  /// In en, this message translates to:
  /// **'Write a post'**
  String get writePost;

  /// No description provided for @newPostHint.
  ///
  /// In en, this message translates to:
  /// **'What do you want to share?'**
  String get newPostHint;

  /// No description provided for @postButton.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postButton;

  /// No description provided for @posted.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get posted;

  /// No description provided for @feedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Be the first to post!'**
  String get feedEmpty;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @comment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get comment;

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @likeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 like} other{{count} likes}}'**
  String likeCount(int count);

  /// No description provided for @commentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String commentCount(int count);

  /// No description provided for @commentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No comments yet. Be the first to comment!'**
  String get commentsEmpty;

  /// No description provided for @writeComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get writeComment;

  /// No description provided for @sendButton.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendButton;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @replyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String replyingTo(String name);

  /// No description provided for @cancelReply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get cancelReply;

  /// No description provided for @viewReplies.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View 1 reply} other{View {count} replies}}'**
  String viewReplies(int count);

  /// No description provided for @viewMoreReplies.
  ///
  /// In en, this message translates to:
  /// **'View more replies'**
  String get viewMoreReplies;

  /// No description provided for @tagEmpty.
  ///
  /// In en, this message translates to:
  /// **'No posts with this tag yet.'**
  String get tagEmpty;

  /// No description provided for @followingLabel.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingLabel;

  /// No description provided for @yourStory.
  ///
  /// In en, this message translates to:
  /// **'Your story'**
  String get yourStory;

  /// No description provided for @addToStory.
  ///
  /// In en, this message translates to:
  /// **'Add to your story'**
  String get addToStory;

  /// No description provided for @profileAddStory.
  ///
  /// In en, this message translates to:
  /// **'Add a story'**
  String get profileAddStory;

  /// No description provided for @thoughtsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thought} other{{count}{more} thoughts}} · latest {date}'**
  String thoughtsSummary(int count, String more, String date);

  /// No description provided for @thoughtsPosition.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}'**
  String thoughtsPosition(int index, String total);

  /// No description provided for @thoughtsAsList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get thoughtsAsList;

  /// No description provided for @thoughtsAsCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get thoughtsAsCards;

  /// No description provided for @thoughtsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create new'**
  String get thoughtsCreate;

  /// No description provided for @thoughtsSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe down for older thoughts'**
  String get thoughtsSwipeHint;

  /// No description provided for @thoughtsSwipeBoth.
  ///
  /// In en, this message translates to:
  /// **'Down for older, up for newer'**
  String get thoughtsSwipeBoth;

  /// No description provided for @thoughtsOldest.
  ///
  /// In en, this message translates to:
  /// **'This is your oldest thought'**
  String get thoughtsOldest;

  /// No description provided for @thoughtOlder.
  ///
  /// In en, this message translates to:
  /// **'Older thought'**
  String get thoughtOlder;

  /// No description provided for @thoughtNewer.
  ///
  /// In en, this message translates to:
  /// **'Newer thought'**
  String get thoughtNewer;

  /// No description provided for @thoughtLabel.
  ///
  /// In en, this message translates to:
  /// **'Thought'**
  String get thoughtLabel;

  /// No description provided for @sharePostText.
  ///
  /// In en, this message translates to:
  /// **'{body}\n\n{author} on ProCap: {link}'**
  String sharePostText(String body, String author, String link);

  /// No description provided for @sharePost.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get sharePost;

  /// No description provided for @storyPosted.
  ///
  /// In en, this message translates to:
  /// **'Added to your story'**
  String get storyPosted;

  /// No description provided for @storyAgeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String storyAgeMinutes(int minutes);

  /// No description provided for @storyAgeHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String storyAgeHours(int hours);

  /// No description provided for @storyOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s story'**
  String storyOf(String name);

  /// No description provided for @storyViewedBy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No views yet} =1{Viewed by 1} other{Viewed by {count}}}'**
  String storyViewedBy(int count);

  /// No description provided for @storyNext.
  ///
  /// In en, this message translates to:
  /// **'Next story'**
  String get storyNext;

  /// No description provided for @storyReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Send message…'**
  String get storyReplyHint;

  /// No description provided for @storyYouReplied.
  ///
  /// In en, this message translates to:
  /// **'You replied to their story'**
  String get storyYouReplied;

  /// No description provided for @storyRepliedToYours.
  ///
  /// In en, this message translates to:
  /// **'Replied to your story'**
  String get storyRepliedToYours;

  /// No description provided for @storyNoViewsYet.
  ///
  /// In en, this message translates to:
  /// **'No one has viewed this story yet.'**
  String get storyNoViewsYet;

  /// No description provided for @storyDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get storyDraw;

  /// No description provided for @storyText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get storyText;

  /// No description provided for @storyUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get storyUndo;

  /// No description provided for @storyResizeText.
  ///
  /// In en, this message translates to:
  /// **'Resize text'**
  String get storyResizeText;

  /// No description provided for @storySticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get storySticker;

  /// No description provided for @storyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get storyRemove;

  /// No description provided for @emoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get emoji;

  /// No description provided for @storyStickersTab.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get storyStickersTab;

  /// No description provided for @stickerOpenHouse.
  ///
  /// In en, this message translates to:
  /// **'Open house'**
  String get stickerOpenHouse;

  /// No description provided for @stickerSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get stickerSold;

  /// No description provided for @stickerNewListing.
  ///
  /// In en, this message translates to:
  /// **'New listing'**
  String get stickerNewListing;

  /// No description provided for @stickerPriceDrop.
  ///
  /// In en, this message translates to:
  /// **'Price drop'**
  String get stickerPriceDrop;

  /// No description provided for @stickerForRent.
  ///
  /// In en, this message translates to:
  /// **'For rent'**
  String get stickerForRent;

  /// No description provided for @stickerSiteVisit.
  ///
  /// In en, this message translates to:
  /// **'Site visit'**
  String get stickerSiteVisit;

  /// No description provided for @stickerCallMe.
  ///
  /// In en, this message translates to:
  /// **'Call me'**
  String get stickerCallMe;

  /// No description provided for @stickerReadyToMove.
  ///
  /// In en, this message translates to:
  /// **'Ready to move'**
  String get stickerReadyToMove;

  /// No description provided for @storyShare.
  ///
  /// In en, this message translates to:
  /// **'Share to story'**
  String get storyShare;

  /// No description provided for @storyDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get storyDone;

  /// No description provided for @storyTextHint.
  ///
  /// In en, this message translates to:
  /// **'Type something'**
  String get storyTextHint;

  /// No description provided for @storyStyleClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get storyStyleClassic;

  /// No description provided for @storyStyleStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get storyStyleStrong;

  /// No description provided for @storyStyleNeon.
  ///
  /// In en, this message translates to:
  /// **'Neon'**
  String get storyStyleNeon;

  /// No description provided for @storyStyleTypewriter.
  ///
  /// In en, this message translates to:
  /// **'Typewriter'**
  String get storyStyleTypewriter;

  /// No description provided for @storyMarkerThin.
  ///
  /// In en, this message translates to:
  /// **'Thin marker'**
  String get storyMarkerThin;

  /// No description provided for @storyMarkerMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium marker'**
  String get storyMarkerMedium;

  /// No description provided for @storyMarkerThick.
  ///
  /// In en, this message translates to:
  /// **'Thick marker'**
  String get storyMarkerThick;

  /// No description provided for @colourWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get colourWhite;

  /// No description provided for @colourBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get colourBlack;

  /// No description provided for @colourLightBlue.
  ///
  /// In en, this message translates to:
  /// **'Light blue'**
  String get colourLightBlue;

  /// No description provided for @colourBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colourBlue;

  /// No description provided for @colourYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colourYellow;

  /// No description provided for @colourRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colourRed;

  /// No description provided for @colourGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colourGreen;

  /// No description provided for @colourPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colourPink;

  /// No description provided for @colourPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colourPurple;

  /// No description provided for @addPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get addPhotos;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @photoLimitReached.
  ///
  /// In en, this message translates to:
  /// **'{count} photos added (the most)'**
  String photoLimitReached(int count);

  /// Which photo is shown, in the full-screen photo view and for screen readers on the feed.
  ///
  /// In en, this message translates to:
  /// **'Photo {current} of {total}'**
  String photoOfCount(int current, int total);

  /// No description provided for @postedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get postedJustNow;

  /// No description provided for @postedMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String postedMinutesAgo(int minutes);

  /// No description provided for @postedHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour ago} other{{hours} hours ago}}'**
  String postedHoursAgo(int hours);

  /// No description provided for @postedDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day ago} other{{days} days ago}}'**
  String postedDaysAgo(int days);

  /// No description provided for @errorPostingTooFast.
  ///
  /// In en, this message translates to:
  /// **'You are posting too fast. Wait a little and try again.'**
  String get errorPostingTooFast;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreOptions;

  /// Menu item on someone else's feed post: show fewer posts like it.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get notInterested;

  /// No description provided for @postHiddenFewerLikeThis.
  ///
  /// In en, this message translates to:
  /// **'Hidden. You\'ll see fewer posts like this.'**
  String get postHiddenFewerLikeThis;

  /// No description provided for @reportPost.
  ///
  /// In en, this message translates to:
  /// **'Report post'**
  String get reportPost;

  /// No description provided for @reportComment.
  ///
  /// In en, this message translates to:
  /// **'Report comment'**
  String get reportComment;

  /// No description provided for @reportWhy.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this?'**
  String get reportWhy;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonScam.
  ///
  /// In en, this message translates to:
  /// **'Fake or fraud'**
  String get reportReasonScam;

  /// No description provided for @reportReasonAbuse.
  ///
  /// In en, this message translates to:
  /// **'Abuse or hate'**
  String get reportReasonAbuse;

  /// No description provided for @reportReasonAdult.
  ///
  /// In en, this message translates to:
  /// **'Nudity or sexual'**
  String get reportReasonAdult;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportReasonOther;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Our team will check it within 24 hours.'**
  String get reportSent;

  /// No description provided for @chatsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No chats yet. Open someone\'s profile and tap Message.'**
  String get chatsEmpty;

  /// No description provided for @messageButton.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageButton;

  /// No description provided for @chatHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatHint;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hello!'**
  String get chatEmpty;

  /// No description provided for @chatPreviewMine.
  ///
  /// In en, this message translates to:
  /// **'You: {message}'**
  String chatPreviewMine(String message);

  /// No description provided for @messageSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get messageSending;

  /// No description provided for @messageSentLabel.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get messageSentLabel;

  /// No description provided for @messageNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent. Tap to try again.'**
  String get messageNotSent;

  /// No description provided for @chatPartnerGone.
  ///
  /// In en, this message translates to:
  /// **'This account was deleted.'**
  String get chatPartnerGone;

  /// No description provided for @requestedButton.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get requestedButton;

  /// No description provided for @acceptButton.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptButton;

  /// No description provided for @declineButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get declineButton;

  /// No description provided for @followButton.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get followButton;

  /// No description provided for @followingButton.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingButton;

  /// No description provided for @companiesInYourCity.
  ///
  /// In en, this message translates to:
  /// **'Companies in your city'**
  String get companiesInYourCity;

  /// No description provided for @noCityCompanies.
  ///
  /// In en, this message translates to:
  /// **'No companies from your city yet.'**
  String get noCityCompanies;

  /// No description provided for @companyFollowers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 follower} other{{count} followers}}'**
  String companyFollowers(int count);

  /// No description provided for @companyProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get companyProjects;

  /// No description provided for @companyNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects yet.'**
  String get companyNoProjects;

  /// No description provided for @companyNotFound.
  ///
  /// In en, this message translates to:
  /// **'This company is no longer on ProCap.'**
  String get companyNotFound;

  /// No description provided for @exploreCities.
  ///
  /// In en, this message translates to:
  /// **'Explore cities'**
  String get exploreCities;

  /// No description provided for @companiesTab.
  ///
  /// In en, this message translates to:
  /// **'Companies'**
  String get companiesTab;

  /// No description provided for @projectsTab.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTab;

  /// No description provided for @noCityProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects in this city yet.'**
  String get noCityProjects;

  /// No description provided for @portfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get portfolio;

  /// No description provided for @addToPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Add to portfolio'**
  String get addToPortfolio;

  /// No description provided for @removeFromPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeFromPortfolio;

  /// No description provided for @portfolioRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from portfolio'**
  String get portfolioRemoved;

  /// No description provided for @portfolioProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get portfolioProject;

  /// No description provided for @portfolioAchievement.
  ///
  /// In en, this message translates to:
  /// **'Achievement'**
  String get portfolioAchievement;

  /// No description provided for @portfolioTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get portfolioTitleLabel;

  /// No description provided for @portfolioYearLabel.
  ///
  /// In en, this message translates to:
  /// **'Year (optional)'**
  String get portfolioYearLabel;

  /// No description provided for @portfolioDetailLabel.
  ///
  /// In en, this message translates to:
  /// **'A line about it (optional)'**
  String get portfolioDetailLabel;

  /// No description provided for @portfolioInvalid.
  ///
  /// In en, this message translates to:
  /// **'Add a name, and a year like 2024 if you give one.'**
  String get portfolioInvalid;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @friendsMap.
  ///
  /// In en, this message translates to:
  /// **'Friends map'**
  String get friendsMap;

  /// No description provided for @friendsMapHint.
  ///
  /// In en, this message translates to:
  /// **'See which area your friends are in, and let them see yours. Friends are people you follow who follow you back. Only an area about a kilometre wide is shared, never your exact place.'**
  String get friendsMapHint;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @noFriendsOnMap.
  ///
  /// In en, this message translates to:
  /// **'None of your friends share their area yet.'**
  String get noFriendsOnMap;

  /// No description provided for @hideMyArea.
  ///
  /// In en, this message translates to:
  /// **'Hide my area from…'**
  String get hideMyArea;

  /// No description provided for @hiddenOnMap.
  ///
  /// In en, this message translates to:
  /// **'Hidden from them'**
  String get hiddenOnMap;

  /// No description provided for @companyOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers and targets'**
  String get companyOffers;

  /// No description provided for @offerIncentive.
  ///
  /// In en, this message translates to:
  /// **'Incentive'**
  String get offerIncentive;

  /// No description provided for @offerTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get offerTarget;

  /// No description provided for @offerTill.
  ///
  /// In en, this message translates to:
  /// **'Till {date}'**
  String offerTill(String date);

  /// No description provided for @imInButton.
  ///
  /// In en, this message translates to:
  /// **'I\'m in'**
  String get imInButton;

  /// No description provided for @youAreInButton.
  ///
  /// In en, this message translates to:
  /// **'You\'re in'**
  String get youAreInButton;

  /// No description provided for @requestsFromCompanies.
  ///
  /// In en, this message translates to:
  /// **'Requests from companies'**
  String get requestsFromCompanies;

  /// No description provided for @companyRequestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No requests from companies.'**
  String get companyRequestsEmpty;

  /// No description provided for @requestDeleted.
  ///
  /// In en, this message translates to:
  /// **'Request deleted'**
  String get requestDeleted;

  /// No description provided for @notifyContactRequest.
  ///
  /// In en, this message translates to:
  /// **'{name} from a company sent you an offer. Tap to see it'**
  String notifyContactRequest(String name);

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled'**
  String get requestCancelled;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @myNetwork.
  ///
  /// In en, this message translates to:
  /// **'My network'**
  String get myNetwork;

  /// No description provided for @peopleYouMayKnow.
  ///
  /// In en, this message translates to:
  /// **'People you may know'**
  String get peopleYouMayKnow;

  /// No description provided for @myFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get myFriends;

  /// No description provided for @noFriends.
  ///
  /// In en, this message translates to:
  /// **'No friends yet. When you and someone follow each other, they show here.'**
  String get noFriends;

  /// No description provided for @noSuggestions.
  ///
  /// In en, this message translates to:
  /// **'No suggestions right now.'**
  String get noSuggestions;

  /// No description provided for @errorStrangerChatLimit.
  ///
  /// In en, this message translates to:
  /// **'You can start 5 chats with people who are not your friends. When you follow each other, you can chat freely.'**
  String get errorStrangerChatLimit;

  /// No description provided for @reportMessage.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get reportMessage;

  /// No description provided for @messageDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get messageDelivered;

  /// No description provided for @messageRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get messageRead;

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get newGroup;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get createGroup;

  /// No description provided for @chooseMembers.
  ///
  /// In en, this message translates to:
  /// **'Choose people'**
  String get chooseMembers;

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupMembers;

  /// No description provided for @groupAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get groupAdmin;

  /// No description provided for @addPeople.
  ///
  /// In en, this message translates to:
  /// **'Add people'**
  String get addPeople;

  /// No description provided for @removeFromGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeFromGroup;

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroup;

  /// No description provided for @addButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addButton;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsEmpty;

  /// No description provided for @someone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get someone;

  /// No description provided for @notifyPostLiked.
  ///
  /// In en, this message translates to:
  /// **'{name} liked your post'**
  String notifyPostLiked(String name);

  /// No description provided for @notifyPostCommented.
  ///
  /// In en, this message translates to:
  /// **'{name} commented on your post'**
  String notifyPostCommented(String name);

  /// No description provided for @notifyCommentReplied.
  ///
  /// In en, this message translates to:
  /// **'{name} replied to your comment'**
  String notifyCommentReplied(String name);

  /// No description provided for @notifyCommentLiked.
  ///
  /// In en, this message translates to:
  /// **'{name} liked your comment'**
  String notifyCommentLiked(String name);

  /// No description provided for @notifyGeneral.
  ///
  /// In en, this message translates to:
  /// **'You have a new update'**
  String get notifyGeneral;

  /// No description provided for @notifyContentRemoved.
  ///
  /// In en, this message translates to:
  /// **'We removed something you shared because it broke the ProCap rules'**
  String get notifyContentRemoved;

  /// No description provided for @notifyModerationWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: something you shared broke the ProCap rules. Three warnings close your account'**
  String get notifyModerationWarning;

  /// No description provided for @notifyVerificationApproved.
  ///
  /// In en, this message translates to:
  /// **'You are RERA verified. Your tick now shows everywhere'**
  String get notifyVerificationApproved;

  /// No description provided for @notifyVerificationRejected.
  ///
  /// In en, this message translates to:
  /// **'Your RERA check was not approved. Tap to see why and send again'**
  String get notifyVerificationRejected;

  /// No description provided for @notifySettingChatMessages.
  ///
  /// In en, this message translates to:
  /// **'Chat messages'**
  String get notifySettingChatMessages;

  /// No description provided for @notifySettingMessagePreview.
  ///
  /// In en, this message translates to:
  /// **'Show message text'**
  String get notifySettingMessagePreview;

  /// No description provided for @notifySettingMessagePreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Off: the lock screen says only “New message”'**
  String get notifySettingMessagePreviewHint;

  /// No description provided for @notifySettingLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes on my posts'**
  String get notifySettingLikes;

  /// No description provided for @notifySettingComments.
  ///
  /// In en, this message translates to:
  /// **'Comments on my posts'**
  String get notifySettingComments;

  /// No description provided for @notifySettingReplies.
  ///
  /// In en, this message translates to:
  /// **'Replies to my comments'**
  String get notifySettingReplies;

  /// No description provided for @notifySettingCommentLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes on my comments'**
  String get notifySettingCommentLikes;

  /// No description provided for @sendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get sendPhoto;

  /// No description provided for @voiceButton.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voiceButton;

  /// No description provided for @holdToRecord.
  ///
  /// In en, this message translates to:
  /// **'Hold the Voice button while you speak, then let go to send.'**
  String get holdToRecord;

  /// No description provided for @releaseToSend.
  ///
  /// In en, this message translates to:
  /// **'Let go to send'**
  String get releaseToSend;

  /// No description provided for @microphoneNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone in your phone\'s settings to send voice messages.'**
  String get microphoneNeeded;

  /// No description provided for @chatPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhoto;

  /// No description provided for @chatVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get chatVoiceMessage;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @myGroups.
  ///
  /// In en, this message translates to:
  /// **'My groups'**
  String get myGroups;

  /// No description provided for @noGroupsYet.
  ///
  /// In en, this message translates to:
  /// **'You are not in any group yet. Join one below or create your own.'**
  String get noGroupsYet;

  /// No description provided for @groupsInCity.
  ///
  /// In en, this message translates to:
  /// **'Groups in {city}'**
  String groupsInCity(String city);

  /// No description provided for @memberCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String memberCount(int count);

  /// No description provided for @upvoteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 upvote} other{{count} upvotes}}'**
  String upvoteCount(int count);

  /// No description provided for @replyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reply} other{{count} replies}}'**
  String replyCount(int count);

  /// No description provided for @newThread.
  ///
  /// In en, this message translates to:
  /// **'New thread'**
  String get newThread;

  /// No description provided for @addSubGroup.
  ///
  /// In en, this message translates to:
  /// **'Add sub-group'**
  String get addSubGroup;

  /// No description provided for @joinGroup.
  ///
  /// In en, this message translates to:
  /// **'Join group'**
  String get joinGroup;

  /// No description provided for @joinToRead.
  ///
  /// In en, this message translates to:
  /// **'Join the group to read and start threads.'**
  String get joinToRead;

  /// No description provided for @noThreadsYet.
  ///
  /// In en, this message translates to:
  /// **'No threads yet. Start the first one!'**
  String get noThreadsYet;

  /// No description provided for @noRepliesYet.
  ///
  /// In en, this message translates to:
  /// **'No replies yet.'**
  String get noRepliesYet;

  /// No description provided for @replyPostedBelow.
  ///
  /// In en, this message translates to:
  /// **'Reply posted. Scroll down to see it.'**
  String get replyPostedBelow;

  /// No description provided for @writeReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get writeReply;

  /// No description provided for @groupDescription.
  ///
  /// In en, this message translates to:
  /// **'About the group (optional)'**
  String get groupDescription;

  /// No description provided for @threadTitle.
  ///
  /// In en, this message translates to:
  /// **'Your question or topic'**
  String get threadTitle;

  /// No description provided for @threadDetails.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get threadDetails;

  /// No description provided for @errorRemovedFromGroup.
  ///
  /// In en, this message translates to:
  /// **'An admin removed you from this group.'**
  String get errorRemovedFromGroup;

  /// No description provided for @shareButton.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareButton;

  /// No description provided for @shareMyProfile.
  ///
  /// In en, this message translates to:
  /// **'Share my profile'**
  String get shareMyProfile;

  /// No description provided for @shareCardProfile.
  ///
  /// In en, this message translates to:
  /// **'Real estate professional on ProCap'**
  String get shareCardProfile;

  /// No description provided for @shareCardCertificate.
  ///
  /// In en, this message translates to:
  /// **'Earned a certificate in'**
  String get shareCardCertificate;

  /// No description provided for @shareCardBadge.
  ///
  /// In en, this message translates to:
  /// **'Unlocked the badge'**
  String get shareCardBadge;

  /// No description provided for @shareCardScore.
  ///
  /// In en, this message translates to:
  /// **'New score'**
  String get shareCardScore;

  /// No description provided for @shareCardFooter.
  ///
  /// In en, this message translates to:
  /// **'Scan to see my profile. Get your own on ProCap.'**
  String get shareCardFooter;

  /// No description provided for @shareCardMessage.
  ///
  /// In en, this message translates to:
  /// **'See my ProCap profile:'**
  String get shareCardMessage;

  /// No description provided for @showOnWebTitle.
  ///
  /// In en, this message translates to:
  /// **'Show my profile on the web'**
  String get showOnWebTitle;

  /// No description provided for @showOnWebDetail.
  ///
  /// In en, this message translates to:
  /// **'Anyone with your link sees your name, photo, city, company, skills and verified tick. Never your phone number.'**
  String get showOnWebDetail;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWhat.
  ///
  /// In en, this message translates to:
  /// **'Your profile, posts, comments, messages and followers disappear from ProCap at once.'**
  String get deleteAccountWhat;

  /// No description provided for @deleteAccountUndo.
  ///
  /// In en, this message translates to:
  /// **'Changed your mind? Sign in again within 30 days and restore everything. After 30 days it is gone for good.'**
  String get deleteAccountUndo;

  /// No description provided for @accountDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'You deleted your account'**
  String get accountDeletedTitle;

  /// No description provided for @accountDeletedDetail.
  ///
  /// In en, this message translates to:
  /// **'It will be removed for good on {day}. Restore it to carry on where you left off.'**
  String accountDeletedDetail(String day);

  /// No description provided for @restoreAccount.
  ///
  /// In en, this message translates to:
  /// **'Restore my account'**
  String get restoreAccount;

  /// No description provided for @downloadMyData.
  ///
  /// In en, this message translates to:
  /// **'Download my data'**
  String get downloadMyData;

  /// No description provided for @dataExportMessage.
  ///
  /// In en, this message translates to:
  /// **'My ProCap data'**
  String get dataExportMessage;

  /// No description provided for @tabFeed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get tabFeed;

  /// No description provided for @tabExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get tabExplore;

  /// No description provided for @tabTours.
  ///
  /// In en, this message translates to:
  /// **'Tours'**
  String get tabTours;

  /// No description provided for @tabGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get tabGames;

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @leaderboardPeopleYouFollow.
  ///
  /// In en, this message translates to:
  /// **'people you follow'**
  String get leaderboardPeopleYouFollow;

  /// No description provided for @leaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Play a level and follow people to see how you rank.'**
  String get leaderboardEmpty;

  /// No description provided for @leaderboardYourPlace.
  ///
  /// In en, this message translates to:
  /// **'You are #{rank} with {stars} stars'**
  String leaderboardYourPlace(int rank, int stars);

  /// No description provided for @gameStars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String gameStars(int count);

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @gamesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play, learn and compete with your network.'**
  String get gamesSubtitle;

  /// No description provided for @featuredGame.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featuredGame;

  /// No description provided for @allGames.
  ///
  /// In en, this message translates to:
  /// **'All games'**
  String get allGames;

  /// No description provided for @gameCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 game} other{{count} games}}'**
  String gameCount(int count);

  /// No description provided for @gameReadyToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s level is ready'**
  String get gameReadyToday;

  /// No description provided for @playGame.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playGame;

  /// No description provided for @moreGamesSoon.
  ///
  /// In en, this message translates to:
  /// **'More games coming soon'**
  String get moreGamesSoon;

  /// No description provided for @realtyRush.
  ///
  /// In en, this message translates to:
  /// **'Realty Rush'**
  String get realtyRush;

  /// No description provided for @towerSort.
  ///
  /// In en, this message translates to:
  /// **'Tower Sort'**
  String get towerSort;

  /// No description provided for @smashCity.
  ///
  /// In en, this message translates to:
  /// **'Smash City'**
  String get smashCity;

  /// No description provided for @realtyRushPitch.
  ///
  /// In en, this message translates to:
  /// **'Put the property photo back together before time runs out.'**
  String get realtyRushPitch;

  /// No description provided for @gameStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1-day streak} other{{count}-day streak}}'**
  String gameStreak(int count);

  /// No description provided for @gamePlayedToday.
  ///
  /// In en, this message translates to:
  /// **'Played today. Come back tomorrow'**
  String get gamePlayedToday;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @nightMode.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get nightMode;

  /// No description provided for @dayMode.
  ///
  /// In en, this message translates to:
  /// **'Day mode'**
  String get dayMode;

  /// No description provided for @lensMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get lensMap;

  /// No description provided for @lensCommunities.
  ///
  /// In en, this message translates to:
  /// **'Communities'**
  String get lensCommunities;

  /// No description provided for @lensQa.
  ///
  /// In en, this message translates to:
  /// **'Q&A'**
  String get lensQa;

  /// No description provided for @bytes.
  ///
  /// In en, this message translates to:
  /// **'Bytes'**
  String get bytes;

  /// No description provided for @dropByte.
  ///
  /// In en, this message translates to:
  /// **'Drop a byte'**
  String get dropByte;

  /// No description provided for @dropByteHint.
  ///
  /// In en, this message translates to:
  /// **'seen once, then gone'**
  String get dropByteHint;

  /// No description provided for @byteOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get byteOpened;

  /// No description provided for @bytesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Bytes from people you follow show here'**
  String get bytesEmpty;

  /// No description provided for @byteGone.
  ///
  /// In en, this message translates to:
  /// **'This byte is gone. A byte opens only once.'**
  String get byteGone;

  /// No description provided for @byteDropped.
  ///
  /// In en, this message translates to:
  /// **'Byte dropped. It disappears in 24 hours.'**
  String get byteDropped;

  /// No description provided for @gridEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos yet. Tap + to post the first one.'**
  String get gridEmpty;

  /// No description provided for @toursEmpty.
  ///
  /// In en, this message translates to:
  /// **'No property tours yet.'**
  String get toursEmpty;

  /// No description provided for @tourVideoError.
  ///
  /// In en, this message translates to:
  /// **'This video could not play. Check your internet.'**
  String get tourVideoError;

  /// No description provided for @tourPlay.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get tourPlay;

  /// No description provided for @tourPause.
  ///
  /// In en, this message translates to:
  /// **'Pause video'**
  String get tourPause;

  /// No description provided for @nearbyListings.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get nearbyListings;

  /// No description provided for @nearbyVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get nearbyVisits;

  /// No description provided for @nearbyRentals.
  ///
  /// In en, this message translates to:
  /// **'Rentals'**
  String get nearbyRentals;

  /// No description provided for @addLocation.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get addLocation;

  /// No description provided for @removeLocation.
  ///
  /// In en, this message translates to:
  /// **'Remove location'**
  String get removeLocation;

  /// No description provided for @placeAdded.
  ///
  /// In en, this message translates to:
  /// **'Location added'**
  String get placeAdded;

  /// No description provided for @placeHint.
  ///
  /// In en, this message translates to:
  /// **'Type the area\'s name, or move the map to put the pin on the place. People see it to about 100 metres.'**
  String get placeHint;

  /// No description provided for @searchPlace.
  ///
  /// In en, this message translates to:
  /// **'Search a place'**
  String get searchPlace;

  /// No description provided for @placeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No place found with this name. Move the map to the place and type the name yourself.'**
  String get placeNotFound;

  /// No description provided for @placesCredit.
  ///
  /// In en, this message translates to:
  /// **'Place names from OpenStreetMap'**
  String get placesCredit;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Area name (optional)'**
  String get placeName;

  /// No description provided for @placeNameExample.
  ///
  /// In en, this message translates to:
  /// **'Like Malviya Nagar'**
  String get placeNameExample;

  /// No description provided for @goToMyArea.
  ///
  /// In en, this message translates to:
  /// **'Go to my area'**
  String get goToMyArea;

  /// No description provided for @placeNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location on your phone, or move the map yourself.'**
  String get placeNeedsLocation;

  /// No description provided for @placeKindQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is it? (optional)'**
  String get placeKindQuestion;

  /// No description provided for @placeKindListing.
  ///
  /// In en, this message translates to:
  /// **'Listing'**
  String get placeKindListing;

  /// No description provided for @placeKindVisit.
  ///
  /// In en, this message translates to:
  /// **'Site visit'**
  String get placeKindVisit;

  /// No description provided for @placeKindRental.
  ///
  /// In en, this message translates to:
  /// **'Rental'**
  String get placeKindRental;

  /// No description provided for @useThisPlace.
  ///
  /// In en, this message translates to:
  /// **'Use this place'**
  String get useThisPlace;

  /// No description provided for @seePost.
  ///
  /// In en, this message translates to:
  /// **'See post'**
  String get seePost;

  /// No description provided for @postTitle.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postTitle;

  /// No description provided for @nearbyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No postings near you yet.'**
  String get nearbyEmpty;

  /// No description provided for @nearbyNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location to see postings near you.'**
  String get nearbyNeedsLocation;

  /// No description provided for @askQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get askQuestion;

  /// No description provided for @ask.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get ask;

  /// No description provided for @sortTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get sortTop;

  /// No description provided for @sortNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get sortNew;

  /// No description provided for @sortUnsolved.
  ///
  /// In en, this message translates to:
  /// **'Unsolved'**
  String get sortUnsolved;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @topicReraLegal.
  ///
  /// In en, this message translates to:
  /// **'RERA & legal'**
  String get topicReraLegal;

  /// No description provided for @topicHomeLoans.
  ///
  /// In en, this message translates to:
  /// **'Home loans'**
  String get topicHomeLoans;

  /// No description provided for @topicTaxesFees.
  ///
  /// In en, this message translates to:
  /// **'Taxes & fees'**
  String get topicTaxesFees;

  /// No description provided for @topicRentals.
  ///
  /// In en, this message translates to:
  /// **'Rentals'**
  String get topicRentals;

  /// No description provided for @topicLand.
  ///
  /// In en, this message translates to:
  /// **'Land'**
  String get topicLand;

  /// No description provided for @topicSociety.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get topicSociety;

  /// No description provided for @solved.
  ///
  /// In en, this message translates to:
  /// **'Solved'**
  String get solved;

  /// No description provided for @qaEmpty.
  ///
  /// In en, this message translates to:
  /// **'No questions yet. Ask the first one!'**
  String get qaEmpty;

  /// No description provided for @questionTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get questionTitleLabel;

  /// No description provided for @questionTitleError.
  ///
  /// In en, this message translates to:
  /// **'Write at least 10 letters'**
  String get questionTitleError;

  /// No description provided for @questionDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'More details (optional)'**
  String get questionDetailsLabel;

  /// No description provided for @topicLabel.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get topicLabel;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// No description provided for @writeAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get writeAnswer;

  /// No description provided for @postAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get postAnswer;

  /// No description provided for @markSolved.
  ///
  /// In en, this message translates to:
  /// **'Mark as solved'**
  String get markSolved;

  /// No description provided for @upvote.
  ///
  /// In en, this message translates to:
  /// **'Upvote'**
  String get upvote;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @nearbyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 posting within {km} km} other{{count} postings within {km} km}}'**
  String nearbyCount(int count, int km);

  /// No description provided for @distanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String distanceKm(String km);

  /// No description provided for @answerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No answers} =1{1 answer} other{{count} answers}}'**
  String answerCount(int count);

  /// No description provided for @headlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Headline (optional)'**
  String get headlineLabel;

  /// No description provided for @headlineHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Residential broker · Malviya Nagar'**
  String get headlineHint;

  /// No description provided for @bioLabel.
  ///
  /// In en, this message translates to:
  /// **'About you (optional)'**
  String get bioLabel;

  /// No description provided for @savePost.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get savePost;

  /// No description provided for @unsavePost.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get unsavePost;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @profilePosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get profilePosts;

  /// No description provided for @profileThoughts.
  ///
  /// In en, this message translates to:
  /// **'Thoughts'**
  String get profileThoughts;

  /// No description provided for @profileAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get profileAchievements;

  /// No description provided for @profilePostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your photo posts show here. Tap Create at the top to post one.'**
  String get profilePostsEmpty;

  /// No description provided for @profileThoughtsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your posts without photos show here.'**
  String get profileThoughtsEmpty;

  /// No description provided for @personPostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photo posts yet.'**
  String get personPostsEmpty;

  /// No description provided for @personThoughtsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No thoughts yet.'**
  String get personThoughtsEmpty;

  /// No description provided for @savedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Tap the bookmark on a post to keep it here.'**
  String get savedEmpty;

  /// No description provided for @chatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// No description provided for @unreadChats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread chat} other{{count} unread chats}}'**
  String unreadChats(int count);

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get allCaughtUp;

  /// No description provided for @searchChats.
  ///
  /// In en, this message translates to:
  /// **'Search people and chats'**
  String get searchChats;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @noMatchingChats.
  ///
  /// In en, this message translates to:
  /// **'No chats match.'**
  String get noMatchingChats;

  /// No description provided for @yourBytes.
  ///
  /// In en, this message translates to:
  /// **'Your bytes'**
  String get yourBytes;

  /// No description provided for @yourBytesLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your bytes, 1 live} other{Your bytes, {count} live}}'**
  String yourBytesLabel(int count);

  /// No description provided for @byteHoursLeft.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =0{Under 1 hour left} =1{1 hour left} other{{hours} hours left}}'**
  String byteHoursLeft(int hours);

  /// No description provided for @myBytesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t dropped any bytes yet. Others see each byte for 24 hours; you keep it here.'**
  String get myBytesEmpty;

  /// No description provided for @bytesLiveNow.
  ///
  /// In en, this message translates to:
  /// **'Live now'**
  String get bytesLiveNow;

  /// No description provided for @bytesEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get bytesEarlier;

  /// No description provided for @bytesEarlierNote.
  ///
  /// In en, this message translates to:
  /// **'Only you can see these.'**
  String get bytesEarlierNote;

  /// No description provided for @bytesDropped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 byte dropped. It disappears in 24 hours.} other{{count} bytes dropped. They disappear in 24 hours.}}'**
  String bytesDropped(int count);

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @bytesNew.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String bytesNew(int count);

  /// No description provided for @yearsShort.
  ///
  /// In en, this message translates to:
  /// **'{years} yr'**
  String yearsShort(int years);

  /// No description provided for @experienceFigure.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get experienceFigure;

  /// No description provided for @answersLabel.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get answersLabel;

  /// No description provided for @noMatchingPeople.
  ///
  /// In en, this message translates to:
  /// **'Nobody matches.'**
  String get noMatchingPeople;

  /// No description provided for @chatSharedPost.
  ///
  /// In en, this message translates to:
  /// **'Shared a post'**
  String get chatSharedPost;

  /// No description provided for @sharedPostUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This post isn\'t available'**
  String get sharedPostUnavailable;

  /// No description provided for @shareNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message…'**
  String get shareNoteHint;

  /// No description provided for @sharedPostBy.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s post'**
  String sharedPostBy(String name);

  /// No description provided for @sendTo.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get sendTo;

  /// No description provided for @shareToOtherApps.
  ///
  /// In en, this message translates to:
  /// **'Share to other apps'**
  String get shareToOtherApps;

  /// No description provided for @shareNoPeople.
  ///
  /// In en, this message translates to:
  /// **'Chat with or follow people to send them posts.'**
  String get shareNoPeople;

  /// No description provided for @followersLabel.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followersLabel;

  /// No description provided for @noFollowers.
  ///
  /// In en, this message translates to:
  /// **'No followers yet.'**
  String get noFollowers;

  /// No description provided for @noFollowing.
  ///
  /// In en, this message translates to:
  /// **'Not following anyone yet.'**
  String get noFollowing;

  /// No description provided for @exploreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Photos from everyone on ProCap.'**
  String get exploreSubtitle;

  /// No description provided for @communitiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Groups for your area, your work and your questions.'**
  String get communitiesSubtitle;

  /// No description provided for @createCommunity.
  ///
  /// In en, this message translates to:
  /// **'Create a community'**
  String get createCommunity;

  /// No description provided for @createCommunitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bring people together around an area, a topic or your work.'**
  String get createCommunitySubtitle;

  /// No description provided for @searchCommunities.
  ///
  /// In en, this message translates to:
  /// **'Search communities'**
  String get searchCommunities;

  /// No description provided for @searchEverythingHint.
  ///
  /// In en, this message translates to:
  /// **'Search people, companies, posts…'**
  String get searchEverythingHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSearch;

  /// No description provided for @searchIntro.
  ///
  /// In en, this message translates to:
  /// **'Find people, companies, communities, hashtags, questions and posts.'**
  String get searchIntro;

  /// No description provided for @searchTypeMore.
  ///
  /// In en, this message translates to:
  /// **'Type at least 3 letters.'**
  String get searchTypeMore;

  /// No description provided for @searchNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for “{query}”.'**
  String searchNothingFound(String query);

  /// No description provided for @searchPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get searchPeople;

  /// No description provided for @searchCompanies.
  ///
  /// In en, this message translates to:
  /// **'Companies'**
  String get searchCompanies;

  /// No description provided for @searchHashtags.
  ///
  /// In en, this message translates to:
  /// **'Hashtags'**
  String get searchHashtags;

  /// No description provided for @searchQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get searchQuestions;

  /// No description provided for @searchPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get searchPosts;

  /// No description provided for @yourCommunities.
  ///
  /// In en, this message translates to:
  /// **'Your communities'**
  String get yourCommunities;

  /// No description provided for @communitiesJoined.
  ///
  /// In en, this message translates to:
  /// **'{count} joined'**
  String communitiesJoined(int count);

  /// No description provided for @joinCommunityHint.
  ///
  /// In en, this message translates to:
  /// **'Join a community to see it here.'**
  String get joinCommunityHint;

  /// No description provided for @noCommunitiesMatch.
  ///
  /// In en, this message translates to:
  /// **'No communities match.'**
  String get noCommunitiesMatch;

  /// No description provided for @communitiesInCity.
  ///
  /// In en, this message translates to:
  /// **'Communities in {city}'**
  String communitiesInCity(String city);

  /// No description provided for @joinCommunity.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinCommunity;

  /// No description provided for @joinedCommunity.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joinedCommunity;

  /// No description provided for @leftCommunity.
  ///
  /// In en, this message translates to:
  /// **'You left {name}'**
  String leftCommunity(String name);

  /// No description provided for @startDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Start a discussion'**
  String get startDiscussion;

  /// No description provided for @discussions.
  ///
  /// In en, this message translates to:
  /// **'Discussions'**
  String get discussions;

  /// No description provided for @discussionsOrder.
  ///
  /// In en, this message translates to:
  /// **'most upvoted first'**
  String get discussionsOrder;

  /// No description provided for @noDiscussionsYet.
  ///
  /// In en, this message translates to:
  /// **'No discussions yet. Start the first one.'**
  String get noDiscussionsYet;

  /// No description provided for @joinToReadCommunity.
  ///
  /// In en, this message translates to:
  /// **'Join to read the discussions and start your own.'**
  String get joinToReadCommunity;

  /// No description provided for @communityPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get communityPreview;

  /// No description provided for @communityName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get communityName;

  /// No description provided for @communityNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Vaishali Nagar resale'**
  String get communityNameHint;

  /// No description provided for @communityNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Your community name'**
  String get communityNamePlaceholder;

  /// No description provided for @communityDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get communityDescription;

  /// No description provided for @communityDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is this community for, and who should join?'**
  String get communityDescriptionHint;

  /// No description provided for @createCommunityButton.
  ///
  /// In en, this message translates to:
  /// **'Create community'**
  String get createCommunityButton;

  /// No description provided for @openCommunity.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String openCommunity(String name);

  /// No description provided for @editPost.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get editPost;

  /// No description provided for @archivePost.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archivePost;

  /// No description provided for @deletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deletePost;

  /// No description provided for @postArchived.
  ///
  /// In en, this message translates to:
  /// **'Post archived. Only you can see it, in Settings → Archive.'**
  String get postArchived;

  /// No description provided for @postDeleted.
  ///
  /// In en, this message translates to:
  /// **'Post deleted'**
  String get postDeleted;

  /// No description provided for @showOnProfile.
  ///
  /// In en, this message translates to:
  /// **'Show on profile'**
  String get showOnProfile;

  /// No description provided for @postBackOnProfile.
  ///
  /// In en, this message translates to:
  /// **'Back on your profile'**
  String get postBackOnProfile;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archiveEmpty.
  ///
  /// In en, this message translates to:
  /// **'Posts you archive show here. Only you can see them.'**
  String get archiveEmpty;

  /// No description provided for @editedLabel.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get editedLabel;

  /// No description provided for @postCannotBeEdited.
  ///
  /// In en, this message translates to:
  /// **'This post can\'t be edited any more.'**
  String get postCannotBeEdited;

  /// No description provided for @levelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get levelsTitle;

  /// No description provided for @levelName.
  ///
  /// In en, this message translates to:
  /// **'{level, select, 1{Naya Saathi} 2{Bronze} 3{Silver} 4{Gold} 5{Platinum} 6{Diamond} other{Level {level}}}'**
  String levelName(String level);

  /// No description provided for @levelNumber.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelNumber(int level);

  /// No description provided for @pointsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point} other{{count} points}}'**
  String pointsCount(int count);

  /// No description provided for @pointsToNext.
  ///
  /// In en, this message translates to:
  /// **'{count} points to {name}'**
  String pointsToNext(int count, String name);

  /// No description provided for @topLevelReached.
  ///
  /// In en, this message translates to:
  /// **'You have reached the top level'**
  String get topLevelReached;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1-day streak} other{{count}-day streak}}'**
  String streakDays(int count);

  /// No description provided for @streakBonusIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more day to the +50 bonus} other{{count} more days to the +50 bonus}}'**
  String streakBonusIn(int count);

  /// No description provided for @streakBonusEarned.
  ///
  /// In en, this message translates to:
  /// **'+50 weekly bonus earned today'**
  String get streakBonusEarned;

  /// No description provided for @longestStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest: {count} days'**
  String longestStreak(int count);

  /// No description provided for @noStreak.
  ///
  /// In en, this message translates to:
  /// **'Post or play today to start a streak'**
  String get noStreak;

  /// No description provided for @allLevels.
  ///
  /// In en, this message translates to:
  /// **'All levels'**
  String get allLevels;

  /// No description provided for @levelStartsAt.
  ///
  /// In en, this message translates to:
  /// **'From {count} points'**
  String levelStartsAt(int count);

  /// No description provided for @yourLevelNow.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get yourLevelNow;

  /// No description provided for @howToEarn.
  ///
  /// In en, this message translates to:
  /// **'How to earn points'**
  String get howToEarn;

  /// No description provided for @earnByPosting.
  ///
  /// In en, this message translates to:
  /// **'Post something: +5, up to 3 a day'**
  String get earnByPosting;

  /// No description provided for @earnByLikes.
  ///
  /// In en, this message translates to:
  /// **'A post liked by 5 people: +2'**
  String get earnByLikes;

  /// No description provided for @earnByGames.
  ///
  /// In en, this message translates to:
  /// **'Clear a game level: +10'**
  String get earnByGames;

  /// No description provided for @earnByStreak.
  ///
  /// In en, this message translates to:
  /// **'Post or play every day: +5, and +50 on every 7th day'**
  String get earnByStreak;

  /// No description provided for @pointsHistory.
  ///
  /// In en, this message translates to:
  /// **'Your points'**
  String get pointsHistory;

  /// No description provided for @seeAllPoints.
  ///
  /// In en, this message translates to:
  /// **'See all points'**
  String get seeAllPoints;

  /// No description provided for @noPointsYet.
  ///
  /// In en, this message translates to:
  /// **'No points yet. Post or play a game to earn your first.'**
  String get noPointsYet;

  /// No description provided for @pointSource.
  ///
  /// In en, this message translates to:
  /// **'{source, select, post{Posted} postRemoved{Post removed} postLiked{Post liked by 5 people} gameLevel{Game level cleared} streakDay{Daily streak} streakWeek{7-day streak bonus} teamMember{Invited friend stayed active} other{Points}}'**
  String pointSource(String source);

  /// No description provided for @badgesTitle.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get badgesTitle;

  /// No description provided for @badgeName.
  ///
  /// In en, this message translates to:
  /// **'{badge, select, foundingMember{Founding Member} firstPost{First post} likedPost{Crowd favourite} streak7{One-week streak} streak30{One-month streak} games10{Game player} other{Badge}}'**
  String badgeName(String badge);

  /// No description provided for @badgeHowTo.
  ///
  /// In en, this message translates to:
  /// **'{badge, select, foundingMember{One of the first 1,000 people on ProCap} firstPost{Share your first post} likedPost{Get 5 people to like a post} streak7{Post or play 7 days in a row} streak30{Post or play 30 days in a row} games10{Clear 10 game levels} other{}}'**
  String badgeHowTo(String badge);

  /// No description provided for @foundingMemberNumber.
  ///
  /// In en, this message translates to:
  /// **'No. {number}'**
  String foundingMemberNumber(int number);

  /// No description provided for @badgeLocked.
  ///
  /// In en, this message translates to:
  /// **'Not earned yet'**
  String get badgeLocked;

  /// No description provided for @levelUpHeadline.
  ///
  /// In en, this message translates to:
  /// **'You reached {name}!'**
  String levelUpHeadline(String name);

  /// No description provided for @newBadgeHeadline.
  ///
  /// In en, this message translates to:
  /// **'New badge!'**
  String get newBadgeHeadline;

  /// No description provided for @celebrationDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get celebrationDone;

  /// No description provided for @levelReached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get levelReached;

  /// No description provided for @levelUnlocks.
  ///
  /// In en, this message translates to:
  /// **'{level, select, 1{Everything in ProCap is open} 2{Your photo gets a Bronze ring} 3{Your photo gets a Silver ring} 4{Your photo gets a Gold ring} 5{You can sell your own courses} 6{A Diamond ring and a star on the city leaderboard} other{}}'**
  String levelUnlocks(String level);

  /// No description provided for @earnByTeam.
  ///
  /// In en, this message translates to:
  /// **'Someone you invited is still active after a week: +50'**
  String get earnByTeam;

  /// No description provided for @cityLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'City leaderboard'**
  String get cityLeaderboard;

  /// No description provided for @leaderboardThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get leaderboardThisWeek;

  /// No description provided for @leaderboardAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get leaderboardAllTime;

  /// No description provided for @cityLeaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one in your city has points yet. Be the first.'**
  String get cityLeaderboardEmpty;

  /// No description provided for @leaderboardNotListed.
  ///
  /// In en, this message translates to:
  /// **'You\'re not in the top 50 yet. Keep posting and playing.'**
  String get leaderboardNotListed;

  /// No description provided for @leaderboardUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated every hour'**
  String get leaderboardUpdated;

  /// No description provided for @youLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// No description provided for @leaderboardPlace.
  ///
  /// In en, this message translates to:
  /// **'Place {place}'**
  String leaderboardPlace(int place);

  /// No description provided for @privateAccount.
  ///
  /// In en, this message translates to:
  /// **'Private account'**
  String get privateAccount;

  /// No description provided for @privateAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Only your followers see your posts, portfolio and tours.'**
  String get privateAccountHint;

  /// No description provided for @privateProfileLocked.
  ///
  /// In en, this message translates to:
  /// **'This account is private. Follow to see their posts.'**
  String get privateProfileLocked;

  /// No description provided for @followRequests.
  ///
  /// In en, this message translates to:
  /// **'Follow requests'**
  String get followRequests;

  /// No description provided for @followRequestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No follow requests'**
  String get followRequestsEmpty;

  /// No description provided for @notifyNewFollower.
  ///
  /// In en, this message translates to:
  /// **'{name} started following you'**
  String notifyNewFollower(String name);

  /// No description provided for @notifyFollowRequested.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to follow you'**
  String notifyFollowRequested(String name);

  /// No description provided for @notifyFollowAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your follow request'**
  String notifyFollowAccepted(String name);

  /// No description provided for @notifySettingNewFollowers.
  ///
  /// In en, this message translates to:
  /// **'New followers'**
  String get notifySettingNewFollowers;

  /// No description provided for @notifySettingFollowAccepted.
  ///
  /// In en, this message translates to:
  /// **'Follow requests accepted'**
  String get notifySettingFollowAccepted;

  /// No description provided for @profileTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get profileTeam;

  /// No description provided for @teamYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get teamYou;

  /// No description provided for @teamYourLeader.
  ///
  /// In en, this message translates to:
  /// **'Your leader'**
  String get teamYourLeader;

  /// No description provided for @teamLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave team'**
  String get teamLeave;

  /// No description provided for @teamLeft.
  ///
  /// In en, this message translates to:
  /// **'You left the team'**
  String get teamLeft;

  /// No description provided for @teamRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from team'**
  String get teamRemove;

  /// No description provided for @teamRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from your team'**
  String get teamRemoved;

  /// No description provided for @teamEmpty.
  ///
  /// In en, this message translates to:
  /// **'No team yet. Open someone\'s profile and tap Add to team.'**
  String get teamEmpty;

  /// No description provided for @teamWhoSees.
  ///
  /// In en, this message translates to:
  /// **'Who sees my team'**
  String get teamWhoSees;

  /// No description provided for @teamOnlyMe.
  ///
  /// In en, this message translates to:
  /// **'Only me'**
  String get teamOnlyMe;

  /// No description provided for @teamFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get teamFollowers;

  /// No description provided for @teamEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get teamEveryone;

  /// No description provided for @teamInvitesHeading.
  ///
  /// In en, this message translates to:
  /// **'Team invites'**
  String get teamInvitesHeading;

  /// No description provided for @teamInviteFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} wants you in their team'**
  String teamInviteFrom(String name);

  /// No description provided for @teamInviteDeclined.
  ///
  /// In en, this message translates to:
  /// **'Invite declined'**
  String get teamInviteDeclined;

  /// No description provided for @teamAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to team'**
  String get teamAdd;

  /// No description provided for @teamInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invite sent'**
  String get teamInviteSent;

  /// No description provided for @teamInviteTakenBack.
  ///
  /// In en, this message translates to:
  /// **'Invite taken back'**
  String get teamInviteTakenBack;

  /// No description provided for @teamJoin.
  ///
  /// In en, this message translates to:
  /// **'Join their team'**
  String get teamJoin;

  /// No description provided for @teamInYourTeam.
  ///
  /// In en, this message translates to:
  /// **'In your team'**
  String get teamInYourTeam;

  /// No description provided for @errorTeamLoop.
  ///
  /// In en, this message translates to:
  /// **'You can\'t join a team that is under you.'**
  String get errorTeamLoop;

  /// No description provided for @notifyTeamInvite.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to add you to their team'**
  String notifyTeamInvite(String name);

  /// No description provided for @notifyTeamJoined.
  ///
  /// In en, this message translates to:
  /// **'{name} joined your team'**
  String notifyTeamJoined(String name);

  /// No description provided for @notifySettingTeamInvites.
  ///
  /// In en, this message translates to:
  /// **'Team invites'**
  String get notifySettingTeamInvites;

  /// No description provided for @notifySettingTeamJoined.
  ///
  /// In en, this message translates to:
  /// **'New team members'**
  String get notifySettingTeamJoined;

  /// No description provided for @teamMyTeam.
  ///
  /// In en, this message translates to:
  /// **'My team'**
  String get teamMyTeam;

  /// No description provided for @teamOnlyMeHint.
  ///
  /// In en, this message translates to:
  /// **'Only you see your team'**
  String get teamOnlyMeHint;

  /// No description provided for @teamFollowersHint.
  ///
  /// In en, this message translates to:
  /// **'People who follow you'**
  String get teamFollowersHint;

  /// No description provided for @teamEveryoneHint.
  ///
  /// In en, this message translates to:
  /// **'Anyone on ProCap'**
  String get teamEveryoneHint;

  /// No description provided for @teamShow.
  ///
  /// In en, this message translates to:
  /// **'Show team'**
  String get teamShow;

  /// No description provided for @teamHide.
  ///
  /// In en, this message translates to:
  /// **'Hide team'**
  String get teamHide;

  /// No description provided for @sponsoredLabel.
  ///
  /// In en, this message translates to:
  /// **'Sponsored'**
  String get sponsoredLabel;

  /// No description provided for @boostInterested.
  ///
  /// In en, this message translates to:
  /// **'I\'m interested'**
  String get boostInterested;

  /// No description provided for @boostInterestSent.
  ///
  /// In en, this message translates to:
  /// **'Interest sent'**
  String get boostInterestSent;

  /// No description provided for @boostInterestSentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {company}. They may contact you.'**
  String boostInterestSentTo(String company);

  /// No description provided for @boostPost.
  ///
  /// In en, this message translates to:
  /// **'Boost post'**
  String get boostPost;

  /// No description provided for @boostWhoSees.
  ///
  /// In en, this message translates to:
  /// **'Who sees it'**
  String get boostWhoSees;

  /// No description provided for @boostAllCities.
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get boostAllCities;

  /// No description provided for @boostHowLong.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get boostHowLong;

  /// No description provided for @boostDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String boostDays(int days);

  /// No description provided for @boostBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get boostBudget;

  /// No description provided for @boostReviewNote.
  ///
  /// In en, this message translates to:
  /// **'BrickBytes checks every boost before it runs. No payment needed now.'**
  String get boostReviewNote;

  /// No description provided for @boostAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'This post already has a boost waiting or running. See it in My boosts.'**
  String get boostAlreadyRunning;

  /// No description provided for @boostSend.
  ///
  /// In en, this message translates to:
  /// **'Send for review'**
  String get boostSend;

  /// No description provided for @boostSent.
  ///
  /// In en, this message translates to:
  /// **'Sent for review'**
  String get boostSent;

  /// No description provided for @myBoosts.
  ///
  /// In en, this message translates to:
  /// **'My boosts'**
  String get myBoosts;

  /// No description provided for @myBoostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No boosts yet. Tap ••• on your post, then Boost post.'**
  String get myBoostsEmpty;

  /// No description provided for @boostStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for review'**
  String get boostStatusPending;

  /// No description provided for @boostStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get boostStatusRunning;

  /// No description provided for @boostStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get boostStatusRejected;

  /// No description provided for @boostStatusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get boostStatusStopped;

  /// No description provided for @boostStatusFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get boostStatusFinished;

  /// No description provided for @boostViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get boostViews;

  /// No description provided for @boostReach.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get boostReach;

  /// No description provided for @boostClicks.
  ///
  /// In en, this message translates to:
  /// **'Taps'**
  String get boostClicks;

  /// No description provided for @boostSpentOf.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent} of {budget}'**
  String boostSpentOf(String spent, String budget);

  /// No description provided for @boostStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get boostStop;

  /// No description provided for @boostStopped.
  ///
  /// In en, this message translates to:
  /// **'Boost stopped'**
  String get boostStopped;

  /// No description provided for @boostWhoSeesHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the people who will see your post.'**
  String get boostWhoSeesHint;

  /// No description provided for @boostMyCityHint.
  ///
  /// In en, this message translates to:
  /// **'People in your city'**
  String get boostMyCityHint;

  /// No description provided for @boostAllCitiesHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone on ProCap'**
  String get boostAllCitiesHint;

  /// No description provided for @boostHowLongHint.
  ///
  /// In en, this message translates to:
  /// **'It shows a little every day. Same money, more days.'**
  String get boostHowLongHint;

  /// No description provided for @boostPerDayShort.
  ///
  /// In en, this message translates to:
  /// **'{perDay} a day'**
  String boostPerDayShort(String perDay);

  /// No description provided for @boostBudgetHint.
  ///
  /// In en, this message translates to:
  /// **'More money, more people see it.'**
  String get boostBudgetHint;

  /// No description provided for @boostTimes.
  ///
  /// In en, this message translates to:
  /// **'{views} times'**
  String boostTimes(String views);

  /// No description provided for @boostYourPost.
  ///
  /// In en, this message translates to:
  /// **'Your post'**
  String get boostYourPost;

  /// No description provided for @boostShownAbout.
  ///
  /// In en, this message translates to:
  /// **'Shown about'**
  String get boostShownAbout;

  /// No description provided for @boostHeroCaption.
  ///
  /// In en, this message translates to:
  /// **'times in people\'s feeds'**
  String get boostHeroCaption;

  /// No description provided for @boostPerDay.
  ///
  /// In en, this message translates to:
  /// **'About {perDay} a day for {days} days'**
  String boostPerDay(String perDay, int days);

  /// No description provided for @consentVisitNamesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show my name when I visit profiles'**
  String get consentVisitNamesTitle;

  /// No description provided for @consentVisitNamesDetail.
  ///
  /// In en, this message translates to:
  /// **'People see you visited their profile, and you see who visited yours. Off: you visit without your name and see only how many visited.'**
  String get consentVisitNamesDetail;

  /// No description provided for @insights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insights;

  /// No description provided for @insightsDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String insightsDays(int days);

  /// No description provided for @insightsProfileVisits.
  ///
  /// In en, this message translates to:
  /// **'Profile visits'**
  String get insightsProfileVisits;

  /// No description provided for @insightsReached.
  ///
  /// In en, this message translates to:
  /// **'People reached'**
  String get insightsReached;

  /// No description provided for @insightsEngagement.
  ///
  /// In en, this message translates to:
  /// **'Likes, comments, shares'**
  String get insightsEngagement;

  /// No description provided for @insightsFollowers.
  ///
  /// In en, this message translates to:
  /// **'New followers'**
  String get insightsFollowers;

  /// No description provided for @insightsPercentVs.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs the {days} days before'**
  String insightsPercentVs(int percent, int days);

  /// No description provided for @insightsSame.
  ///
  /// In en, this message translates to:
  /// **'Same as the {days} days before'**
  String insightsSame(int days);

  /// No description provided for @insightsSameShort.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get insightsSameShort;

  /// No description provided for @insightsUpFrom.
  ///
  /// In en, this message translates to:
  /// **'Up from {before}'**
  String insightsUpFrom(int before);

  /// No description provided for @insightsDownFrom.
  ///
  /// In en, this message translates to:
  /// **'Down from {before}'**
  String insightsDownFrom(int before);

  /// No description provided for @insightsMore.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get insightsMore;

  /// No description provided for @insightsFewer.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get insightsFewer;

  /// No description provided for @insightsPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String insightsPercent(int percent);

  /// No description provided for @insightsReactions.
  ///
  /// In en, this message translates to:
  /// **'How people react'**
  String get insightsReactions;

  /// No description provided for @insightsReactionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No likes, comments or shares in this time.'**
  String get insightsReactionsEmpty;

  /// No description provided for @insightsReactionsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Likes, comments, shares per day'**
  String get insightsReactionsPerDay;

  /// No description provided for @insightsInTotal.
  ///
  /// In en, this message translates to:
  /// **'in total'**
  String get insightsInTotal;

  /// No description provided for @insightsPerHundred.
  ///
  /// In en, this message translates to:
  /// **'{count} likes, comments, shares or saves for every 100 people who saw it'**
  String insightsPerHundred(int count);

  /// No description provided for @insightsSeenBy.
  ///
  /// In en, this message translates to:
  /// **'{people, plural, =1{Seen by 1 person} other{Seen by {people} people}}'**
  String insightsSeenBy(int people);

  /// No description provided for @insightsFollowerGrowth.
  ///
  /// In en, this message translates to:
  /// **'New followers, adding up'**
  String get insightsFollowerGrowth;

  /// No description provided for @insightsWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Views by day of the week'**
  String get insightsWeekdays;

  /// No description provided for @insightsBestWeekday.
  ///
  /// In en, this message translates to:
  /// **'Most people see your posts on {day}'**
  String insightsBestWeekday(String day);

  /// Over a chart that adds up: the total on the last day.
  ///
  /// In en, this message translates to:
  /// **'{count} so far'**
  String insightsSoFar(String count);

  /// No description provided for @insightsReachSoon.
  ///
  /// In en, this message translates to:
  /// **'Ready within an hour'**
  String get insightsReachSoon;

  /// No description provided for @insightsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get insightsPerDay;

  /// Over the daily chart: the highest day's number.
  ///
  /// In en, this message translates to:
  /// **'Best day: {count}'**
  String insightsBestDay(String count);

  /// No description provided for @insightsViewsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Post views per day'**
  String get insightsViewsPerDay;

  /// No description provided for @insightsTopPosts.
  ///
  /// In en, this message translates to:
  /// **'Your best posts'**
  String get insightsTopPosts;

  /// No description provided for @insightsTopPostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No posts in this time. Post something to see how it does.'**
  String get insightsTopPostsEmpty;

  /// No description provided for @insightsTopPostLine.
  ///
  /// In en, this message translates to:
  /// **'{reached} reached · {likes} likes · {comments} comments · {shares} shares'**
  String insightsTopPostLine(int reached, int likes, int comments, int shares);

  /// No description provided for @insightsPhotoPost.
  ///
  /// In en, this message translates to:
  /// **'Photo post'**
  String get insightsPhotoPost;

  /// No description provided for @insightsAudience.
  ///
  /// In en, this message translates to:
  /// **'Who sees your posts'**
  String get insightsAudience;

  /// No description provided for @insightsAudienceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Shown once 5 or more people from one city or level see your posts.'**
  String get insightsAudienceEmpty;

  /// No description provided for @insightsCities.
  ///
  /// In en, this message translates to:
  /// **'Cities'**
  String get insightsCities;

  /// No description provided for @insightsLevels.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get insightsLevels;

  /// No description provided for @insightsPeople.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String insightsPeople(int count);

  /// No description provided for @insightsVisitors.
  ///
  /// In en, this message translates to:
  /// **'Profile visitors'**
  String get insightsVisitors;

  /// No description provided for @insightsVisitorsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No visitors in this time.'**
  String get insightsVisitorsEmpty;

  /// No description provided for @insightsPrivateVisitors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more person visited without showing their name} other{{count} more people visited without showing their name}}'**
  String insightsPrivateVisitors(int count);

  /// No description provided for @insightsVisitorsHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person visited your profile. Show your name when you visit to see who.} other{{count} people visited your profile. Show your name when you visit to see who.}}'**
  String insightsVisitorsHidden(int count);

  /// No description provided for @insightsShowMyName.
  ///
  /// In en, this message translates to:
  /// **'Show my name'**
  String get insightsShowMyName;

  /// No description provided for @postInsights.
  ///
  /// In en, this message translates to:
  /// **'Post insights'**
  String get postInsights;

  /// No description provided for @insightsViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get insightsViews;

  /// No description provided for @insightsLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get insightsLikes;

  /// No description provided for @insightsComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get insightsComments;

  /// No description provided for @insightsShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get insightsShares;

  /// No description provided for @insightsSaves.
  ///
  /// In en, this message translates to:
  /// **'Saves'**
  String get insightsSaves;

  /// No description provided for @insightsFromBoost.
  ///
  /// In en, this message translates to:
  /// **'From your boost: {views} views, {people} people'**
  String insightsFromBoost(int views, int people);

  /// No description provided for @recordVideo.
  ///
  /// In en, this message translates to:
  /// **'Record a video'**
  String get recordVideo;

  /// No description provided for @chooseVideo.
  ///
  /// In en, this message translates to:
  /// **'Video from gallery'**
  String get chooseVideo;

  /// No description provided for @videoTooLong.
  ///
  /// In en, this message translates to:
  /// **'This video is longer than 60 seconds. Choose a shorter one.'**
  String get videoTooLong;

  /// No description provided for @videoTooBig.
  ///
  /// In en, this message translates to:
  /// **'This video is too big. Record a shorter one.'**
  String get videoTooBig;

  /// No description provided for @addTour.
  ///
  /// In en, this message translates to:
  /// **'Add tour'**
  String get addTour;

  /// No description provided for @newTourTitle.
  ///
  /// In en, this message translates to:
  /// **'New tour'**
  String get newTourTitle;

  /// No description provided for @videoTour.
  ///
  /// In en, this message translates to:
  /// **'Video tour'**
  String get videoTour;

  /// No description provided for @tourPreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting your video ready…'**
  String get tourPreparing;

  /// No description provided for @tourPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get tourPlaceLabel;

  /// No description provided for @tourPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Vaishali Nagar'**
  String get tourPlaceHint;

  /// No description provided for @tourCaptionLabel.
  ///
  /// In en, this message translates to:
  /// **'About this property'**
  String get tourCaptionLabel;

  /// No description provided for @postTour.
  ///
  /// In en, this message translates to:
  /// **'Post tour'**
  String get postTour;

  /// No description provided for @postingTour.
  ///
  /// In en, this message translates to:
  /// **'Posting…'**
  String get postingTour;

  /// No description provided for @tourPosted.
  ///
  /// In en, this message translates to:
  /// **'Tour posted'**
  String get tourPosted;

  /// No description provided for @chooseAnotherVideo.
  ///
  /// In en, this message translates to:
  /// **'Choose another video'**
  String get chooseAnotherVideo;

  /// No description provided for @videoLength.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String videoLength(int seconds);

  /// No description provided for @postingStory.
  ///
  /// In en, this message translates to:
  /// **'Adding to your story…'**
  String get postingStory;

  /// No description provided for @photoPost.
  ///
  /// In en, this message translates to:
  /// **'Photo post'**
  String get photoPost;

  /// No description provided for @photoPostHint.
  ///
  /// In en, this message translates to:
  /// **'From your gallery'**
  String get photoPostHint;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @cameraHint.
  ///
  /// In en, this message translates to:
  /// **'Take a photo now'**
  String get cameraHint;

  /// No description provided for @videoTourHint.
  ///
  /// In en, this message translates to:
  /// **'Show a property, 60 sec'**
  String get videoTourHint;

  /// No description provided for @writePostHint.
  ///
  /// In en, this message translates to:
  /// **'Share news or a tip'**
  String get writePostHint;

  /// No description provided for @dropByteCreateHint.
  ///
  /// In en, this message translates to:
  /// **'A photo that opens once, gone in 24 hours'**
  String get dropByteCreateHint;

  /// Follow requests row: the first person and how many more are waiting.
  ///
  /// In en, this message translates to:
  /// **'{name} and {others} others'**
  String followRequestsFrom(String name, String others);

  /// No description provided for @addVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a video'**
  String get addVideoTitle;

  /// No description provided for @addPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhotoTitle;

  /// No description provided for @recordVideoHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 60 seconds'**
  String get recordVideoHint;

  /// No description provided for @chooseVideoHint.
  ///
  /// In en, this message translates to:
  /// **'A video saved on your phone'**
  String get chooseVideoHint;

  /// No description provided for @takePhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Use your camera now'**
  String get takePhotoHint;

  /// No description provided for @byteShapeHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a frame for your byte'**
  String get byteShapeHint;

  /// No description provided for @byteShapeBlob.
  ///
  /// In en, this message translates to:
  /// **'Bubble'**
  String get byteShapeBlob;

  /// No description provided for @byteShapeStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get byteShapeStar;

  /// No description provided for @byteShapeArch.
  ///
  /// In en, this message translates to:
  /// **'Arch'**
  String get byteShapeArch;

  /// No description provided for @byteShapeTicket.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get byteShapeTicket;

  /// No description provided for @byteShapeBurst.
  ///
  /// In en, this message translates to:
  /// **'Burst'**
  String get byteShapeBurst;

  /// No description provided for @businessAccount.
  ///
  /// In en, this message translates to:
  /// **'Business account'**
  String get businessAccount;

  /// No description provided for @businessIntro.
  ///
  /// In en, this message translates to:
  /// **'For developer companies. Send your company\'s details once. After we check them, you can recruit associates and run ads from the company dashboard.'**
  String get businessIntro;

  /// No description provided for @businessNone.
  ///
  /// In en, this message translates to:
  /// **'Register your company'**
  String get businessNone;

  /// No description provided for @businessPending.
  ///
  /// In en, this message translates to:
  /// **'We\'re checking your details. We\'ll email you and tell you here.'**
  String get businessPending;

  /// No description provided for @businessApproved.
  ///
  /// In en, this message translates to:
  /// **'Your company is verified. Open the company dashboard on a computer:'**
  String get businessApproved;

  /// No description provided for @companyLegalName.
  ///
  /// In en, this message translates to:
  /// **'Company\'s registered name'**
  String get companyLegalName;

  /// No description provided for @companyLegalNameHint.
  ///
  /// In en, this message translates to:
  /// **'As on your GST registration'**
  String get companyLegalNameHint;

  /// No description provided for @businessCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get businessCity;

  /// No description provided for @gstNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'GST number'**
  String get gstNumberLabel;

  /// No description provided for @gstNumberHint.
  ///
  /// In en, this message translates to:
  /// **'15 letters and numbers, e.g. 08ABCDE1234F1Z5'**
  String get gstNumberHint;

  /// No description provided for @reraDocumentPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of your RERA registration'**
  String get reraDocumentPhoto;

  /// No description provided for @registeredAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Registered office address'**
  String get registeredAddressLabel;

  /// No description provided for @registeredAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Same as on your GST registration'**
  String get registeredAddressHint;

  /// No description provided for @operatingAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Office you work from (optional)'**
  String get operatingAddressLabel;

  /// No description provided for @operatingAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Only if it\'s different'**
  String get operatingAddressHint;

  /// No description provided for @ownerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner\'s name'**
  String get ownerNameLabel;

  /// No description provided for @ownerMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner\'s mobile number'**
  String get ownerMobileLabel;

  /// No description provided for @ownerEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get ownerEmailLabel;

  /// No description provided for @ownerEmailHint.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you when you\'re verified'**
  String get ownerEmailHint;

  /// No description provided for @businessSent.
  ///
  /// In en, this message translates to:
  /// **'Sent. We\'ll check and email you.'**
  String get businessSent;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @errorFillThisIn.
  ///
  /// In en, this message translates to:
  /// **'Fill this in'**
  String get errorFillThisIn;

  /// No description provided for @errorGstFormat.
  ///
  /// In en, this message translates to:
  /// **'Check the GST number: 15 letters and numbers'**
  String get errorGstFormat;

  /// No description provided for @errorMobileFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number'**
  String get errorMobileFormat;

  /// No description provided for @errorEmailFormat.
  ///
  /// In en, this message translates to:
  /// **'Check the email address'**
  String get errorEmailFormat;

  /// No description provided for @errorAddressShort.
  ///
  /// In en, this message translates to:
  /// **'Write the full address'**
  String get errorAddressShort;

  /// No description provided for @errorReraPhotoNeeded.
  ///
  /// In en, this message translates to:
  /// **'Add a photo of your RERA registration'**
  String get errorReraPhotoNeeded;

  /// No description provided for @errorGstTaken.
  ///
  /// In en, this message translates to:
  /// **'This GST number already has a ProCap business account.'**
  String get errorGstTaken;

  /// No description provided for @errorAlreadyWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your details are already being checked.'**
  String get errorAlreadyWaiting;

  /// No description provided for @errorTooManyToday.
  ///
  /// In en, this message translates to:
  /// **'Too many tries today. Try again tomorrow.'**
  String get errorTooManyToday;

  /// No description provided for @notifyBusinessApproved.
  ///
  /// In en, this message translates to:
  /// **'Your company is verified. Open the company dashboard to start.'**
  String get notifyBusinessApproved;

  /// No description provided for @notifyBusinessRejected.
  ///
  /// In en, this message translates to:
  /// **'Your business details were not approved. Tap to see why.'**
  String get notifyBusinessRejected;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @orLabel.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orLabel;

  /// No description provided for @errorGoogleTaken.
  ///
  /// In en, this message translates to:
  /// **'This Google account is already used by another ProCap account. Add it in Settings, then Email, with a code instead.'**
  String get errorGoogleTaken;

  /// No description provided for @connectGoogle.
  ///
  /// In en, this message translates to:
  /// **'Connect Google'**
  String get connectGoogle;

  /// No description provided for @connectGoogleHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google next time'**
  String get connectGoogleHint;

  /// No description provided for @googleConnected.
  ///
  /// In en, this message translates to:
  /// **'Google connected'**
  String get googleConnected;

  /// No description provided for @loginWithPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to ProCap'**
  String get loginWithPasswordTitle;

  /// No description provided for @loginIdentifierLabel.
  ///
  /// In en, this message translates to:
  /// **'Username, phone or email'**
  String get loginIdentifierLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @loginWithCode.
  ///
  /// In en, this message translates to:
  /// **'Log in with a code instead'**
  String get loginWithCode;

  /// No description provided for @createNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Create new account'**
  String get createNewAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get haveAccount;

  /// No description provided for @signupTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get signupTitle;

  /// No description provided for @signupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will send a 6-digit code to check it is you.'**
  String get signupSubtitle;

  /// No description provided for @signupWithPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get signupWithPhone;

  /// No description provided for @signupWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signupWithEmail;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code we sent to {email}'**
  String emailCodeSentTo(String email);

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmail;

  /// No description provided for @newAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a username and password'**
  String get newAccountTitle;

  /// No description provided for @newAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You will log in with these.'**
  String get newAccountSubtitle;

  /// No description provided for @loginDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your username and password'**
  String get loginDetailsTitle;

  /// No description provided for @loginDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Next time, log in with these instead of a code.'**
  String get loginDetailsSubtitle;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'3–30 small letters, numbers, . or _'**
  String get usernameHint;

  /// No description provided for @usernameFree.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get usernameFree;

  /// No description provided for @createAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountButton;

  /// No description provided for @usernameSaved.
  ///
  /// In en, this message translates to:
  /// **'Username saved'**
  String get usernameSaved;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordSaved;

  /// No description provided for @errorWrongLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong username or password. Check them and try again.'**
  String get errorWrongLogin;

  /// No description provided for @errorUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is taken. Try another.'**
  String get errorUsernameTaken;

  /// No description provided for @errorUsernameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3–30 small letters, numbers, . or _'**
  String get errorUsernameInvalid;

  /// No description provided for @errorUsernameReserved.
  ///
  /// In en, this message translates to:
  /// **'That username is not allowed. Try another.'**
  String get errorUsernameReserved;

  /// No description provided for @errorUsernameTooSoon.
  ///
  /// In en, this message translates to:
  /// **'You can change your username once every 14 days.'**
  String get errorUsernameTooSoon;

  /// No description provided for @errorNumberFull.
  ///
  /// In en, this message translates to:
  /// **'This number already has 3 accounts. Use another number or your email.'**
  String get errorNumberFull;

  /// No description provided for @errorPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get errorPasswordShort;

  /// No description provided for @errorSmsNotReady.
  ///
  /// In en, this message translates to:
  /// **'SMS codes are not ready yet. Sign up with your email or Google.'**
  String get errorSmsNotReady;

  /// No description provided for @errorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the email address.'**
  String get errorEmailInvalid;

  /// No description provided for @errorSmsFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not send the SMS. Check the number and try again.'**
  String get errorSmsFailed;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your username, phone or email. We will send you a code.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @resetCodeSentSms.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to the phone number on your account.'**
  String get resetCodeSentSms;

  /// No description provided for @resetCodeSentEmail.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to the email on your account.'**
  String get resetCodeSentEmail;

  /// No description provided for @saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get saveNewPassword;

  /// No description provided for @resetChooseAccount.
  ///
  /// In en, this message translates to:
  /// **'This number has more than one account. Which one?'**
  String get resetChooseAccount;

  /// No description provided for @resetAccountWithoutUsername.
  ///
  /// In en, this message translates to:
  /// **'The account without a username'**
  String get resetAccountWithoutUsername;

  /// No description provided for @errorEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not send the email. Try again in a few minutes.'**
  String get errorEmailFailed;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// No description provided for @errorPasswordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get errorPasswordsDontMatch;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPasswordLabel;

  /// No description provided for @errorWrongCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t your current password. Try again, or tap Forgot password?'**
  String get errorWrongCurrentPassword;

  /// No description provided for @lensCompanies.
  ///
  /// In en, this message translates to:
  /// **'Companies'**
  String get lensCompanies;

  /// No description provided for @workWithUs.
  ///
  /// In en, this message translates to:
  /// **'Work with us'**
  String get workWithUs;

  /// No description provided for @associateRequested.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get associateRequested;

  /// No description provided for @acceptInvite.
  ///
  /// In en, this message translates to:
  /// **'Accept invite'**
  String get acceptInvite;

  /// No description provided for @declineInvite.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineInvite;

  /// No description provided for @youWorkHere.
  ///
  /// In en, this message translates to:
  /// **'You work here'**
  String get youWorkHere;

  /// No description provided for @leaveCompanyTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this company?'**
  String get leaveCompanyTitle;

  /// No description provided for @leaveCompanyBody.
  ///
  /// In en, this message translates to:
  /// **'You will no longer be able to join its offers and targets.'**
  String get leaveCompanyBody;

  /// No description provided for @leaveCompanyButton.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveCompanyButton;

  /// No description provided for @associateJoined.
  ///
  /// In en, this message translates to:
  /// **'You are now an associate'**
  String get associateJoined;

  /// No description provided for @associateRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The company will reply.'**
  String get associateRequestSent;

  /// No description provided for @offerAssociatesOnly.
  ///
  /// In en, this message translates to:
  /// **'Only for this company\'s associates'**
  String get offerAssociatesOnly;

  /// No description provided for @notifyCompanyInvite.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to work with their company. Tap to see it'**
  String notifyCompanyInvite(String name);

  /// No description provided for @chooseAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Which account?'**
  String get chooseAccountTitle;

  /// No description provided for @chooseAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This Gmail has more than one ProCap account.'**
  String get chooseAccountSubtitle;

  /// No description provided for @chooseAccountNew.
  ///
  /// In en, this message translates to:
  /// **'Make a new account'**
  String get chooseAccountNew;

  /// No description provided for @addEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your Gmail'**
  String get addEmailTitle;

  /// No description provided for @addEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will send a code to it. Then you can sign in with this Gmail.'**
  String get addEmailSubtitle;

  /// No description provided for @emailCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}.'**
  String emailCodeSent(String email);

  /// No description provided for @addEmailButton.
  ///
  /// In en, this message translates to:
  /// **'Add Gmail'**
  String get addEmailButton;

  /// No description provided for @emailAdded.
  ///
  /// In en, this message translates to:
  /// **'Gmail added'**
  String get emailAdded;

  /// No description provided for @errorEmailFull.
  ///
  /// In en, this message translates to:
  /// **'This Gmail already has 3 ProCap accounts.'**
  String get errorEmailFull;

  /// No description provided for @errorHasEmail.
  ///
  /// In en, this message translates to:
  /// **'This account already has its own email.'**
  String get errorHasEmail;

  /// No description provided for @errorSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to open this account.'**
  String get errorSignInAgain;

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// No description provided for @coursesLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Reach Platinum to unlock selling courses'**
  String get coursesLockedTitle;

  /// No description provided for @coursesLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Teach other associates what you know and earn from it. Selling courses opens at level 5, Platinum.'**
  String get coursesLockedBody;

  /// No description provided for @coursesPointsOf.
  ///
  /// In en, this message translates to:
  /// **'{points} of {goal} points'**
  String coursesPointsOf(int points, int goal);

  /// No description provided for @coursesPointsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point to go} other{{count} points to go}}'**
  String coursesPointsLeft(int count);

  /// No description provided for @coursesHowToEarn.
  ///
  /// In en, this message translates to:
  /// **'See how to earn points'**
  String get coursesHowToEarn;

  /// No description provided for @coursesIdeasLocked.
  ///
  /// In en, this message translates to:
  /// **'What you could teach'**
  String get coursesIdeasLocked;

  /// No description provided for @coursesStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'You can sell courses'**
  String get coursesStudioTitle;

  /// No description provided for @coursesStudioBody.
  ///
  /// In en, this message translates to:
  /// **'You reached Platinum. Make a course from what you know, set its price and see who learns from it.'**
  String get coursesStudioBody;

  /// No description provided for @coursesCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a course'**
  String get coursesCreate;

  /// No description provided for @coursesYours.
  ///
  /// In en, this message translates to:
  /// **'Your courses'**
  String get coursesYours;

  /// No description provided for @coursesNoneYet.
  ///
  /// In en, this message translates to:
  /// **'No courses yet. Your first course shows here.'**
  String get coursesNoneYet;

  /// No description provided for @coursesWhatUnlocks.
  ///
  /// In en, this message translates to:
  /// **'What Platinum unlocks'**
  String get coursesWhatUnlocks;

  /// No description provided for @coursesPerkCreate.
  ///
  /// In en, this message translates to:
  /// **'Make courses with video lessons and a test'**
  String get coursesPerkCreate;

  /// No description provided for @coursesPerkPrice.
  ///
  /// In en, this message translates to:
  /// **'Set your own price'**
  String get coursesPerkPrice;

  /// No description provided for @coursesPerkStudents.
  ///
  /// In en, this message translates to:
  /// **'See your students, their scores and what you earn'**
  String get coursesPerkStudents;

  /// No description provided for @coursesIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas to teach'**
  String get coursesIdeas;

  /// No description provided for @coursesIdeaRera.
  ///
  /// In en, this message translates to:
  /// **'RERA basics for new associates'**
  String get coursesIdeaRera;

  /// No description provided for @coursesIdeaLoans.
  ///
  /// In en, this message translates to:
  /// **'Home loans, step by step'**
  String get coursesIdeaLoans;

  /// No description provided for @coursesIdeaSiteVisit.
  ///
  /// In en, this message translates to:
  /// **'Running a great site visit'**
  String get coursesIdeaSiteVisit;

  /// No description provided for @coursesIdeaClosing.
  ///
  /// In en, this message translates to:
  /// **'From first call to closing'**
  String get coursesIdeaClosing;

  /// No description provided for @coursesIdeaPapers.
  ///
  /// In en, this message translates to:
  /// **'Property papers made simple'**
  String get coursesIdeaPapers;

  /// No description provided for @coursesIdeaPlots.
  ///
  /// In en, this message translates to:
  /// **'Plots and land: what to check'**
  String get coursesIdeaPlots;

  /// No description provided for @coursesIdeaPricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing a property right'**
  String get coursesIdeaPricing;

  /// No description provided for @coursesIdeaSocial.
  ///
  /// In en, this message translates to:
  /// **'Selling on WhatsApp and Instagram'**
  String get coursesIdeaSocial;

  /// No description provided for @coursesIdeaRental.
  ///
  /// In en, this message translates to:
  /// **'Renting out homes and shops'**
  String get coursesIdeaRental;

  /// No description provided for @coursesLessons.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lesson} other{{count} lessons}}'**
  String coursesLessons(int count);

  /// No description provided for @newCourseTitle.
  ///
  /// In en, this message translates to:
  /// **'New course'**
  String get newCourseTitle;

  /// No description provided for @courseCoverAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a cover photo'**
  String get courseCoverAdd;

  /// No description provided for @courseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Course name'**
  String get courseNameLabel;

  /// No description provided for @courseAboutLabel.
  ///
  /// In en, this message translates to:
  /// **'What people will learn'**
  String get courseAboutLabel;

  /// No description provided for @coursePriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get coursePriceLabel;

  /// No description provided for @coursePriceHelper.
  ///
  /// In en, this message translates to:
  /// **'0 makes it free'**
  String get coursePriceHelper;

  /// No description provided for @coursePriceTooHigh.
  ///
  /// In en, this message translates to:
  /// **'At most ₹50,000'**
  String get coursePriceTooHigh;

  /// No description provided for @courseLessonsHeading.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get courseLessonsHeading;

  /// No description provided for @courseLessonsHint.
  ///
  /// In en, this message translates to:
  /// **'Add a video for each lesson, up to 5 minutes, and give it a name.'**
  String get courseLessonsHint;

  /// No description provided for @courseLessonTooLong.
  ///
  /// In en, this message translates to:
  /// **'This video is longer than 5 minutes. Choose a shorter one.'**
  String get courseLessonTooLong;

  /// No description provided for @courseAddLesson.
  ///
  /// In en, this message translates to:
  /// **'Add a lesson'**
  String get courseAddLesson;

  /// No description provided for @coursePreparingVideo.
  ///
  /// In en, this message translates to:
  /// **'Getting the video ready…'**
  String get coursePreparingVideo;

  /// No description provided for @courseLessonName.
  ///
  /// In en, this message translates to:
  /// **'Lesson {number} name'**
  String courseLessonName(int number);

  /// No description provided for @courseRemoveLesson.
  ///
  /// In en, this message translates to:
  /// **'Remove lesson'**
  String get courseRemoveLesson;

  /// No description provided for @courseNotReady.
  ///
  /// In en, this message translates to:
  /// **'Add a cover, a name, what people will learn and at least one named lesson.'**
  String get courseNotReady;

  /// No description provided for @courseSend.
  ///
  /// In en, this message translates to:
  /// **'Send for approval'**
  String get courseSend;

  /// No description provided for @courseSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get courseSending;

  /// No description provided for @courseSent.
  ///
  /// In en, this message translates to:
  /// **'Sent for approval. We\'ll tell you when the ProCap team has checked it.'**
  String get courseSent;

  /// No description provided for @courseFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get courseFree;

  /// No description provided for @coursePrice.
  ///
  /// In en, this message translates to:
  /// **'₹{rupees}'**
  String coursePrice(int rupees);

  /// No description provided for @coursesNoneApproved.
  ///
  /// In en, this message translates to:
  /// **'No courses yet. Approved courses from Platinum members show here.'**
  String get coursesNoneApproved;

  /// No description provided for @courseNotFound.
  ///
  /// In en, this message translates to:
  /// **'This course is not available.'**
  String get courseNotFound;

  /// No description provided for @courseBuyingSoon.
  ///
  /// In en, this message translates to:
  /// **'Buying courses is coming soon. Until then, only free courses play.'**
  String get courseBuyingSoon;

  /// No description provided for @courseWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval by the ProCap team'**
  String get courseWaiting;

  /// No description provided for @courseLive.
  ///
  /// In en, this message translates to:
  /// **'Approved: live in Explore'**
  String get courseLive;

  /// No description provided for @courseRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved: {reason}'**
  String courseRejected(String reason);

  /// No description provided for @notifyCourseApproved.
  ///
  /// In en, this message translates to:
  /// **'Your course was approved. It is now live in Explore.'**
  String get notifyCourseApproved;

  /// No description provided for @notifyCourseRejected.
  ///
  /// In en, this message translates to:
  /// **'Your course was not approved. Tap to see why.'**
  String get notifyCourseRejected;

  /// A distance choice on Nearby, such as 3 km.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String nearbyRadius(int km);

  /// No description provided for @searchPeopleByName.
  ///
  /// In en, this message translates to:
  /// **'Search anyone by name'**
  String get searchPeopleByName;

  /// No description provided for @searchNoPeople.
  ///
  /// In en, this message translates to:
  /// **'Nobody found by that name'**
  String get searchNoPeople;

  /// No description provided for @groupInvites.
  ///
  /// In en, this message translates to:
  /// **'Group invites'**
  String get groupInvites;

  /// No description provided for @groupInviteFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you'**
  String groupInviteFrom(String name);

  /// No description provided for @groupInviteJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get groupInviteJoin;

  /// No description provided for @groupInviteDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get groupInviteDecline;

  /// No description provided for @groupInviteDeclined.
  ///
  /// In en, this message translates to:
  /// **'Invite declined'**
  String get groupInviteDeclined;

  /// No description provided for @groupInvitesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No group invites right now'**
  String get groupInvitesEmpty;

  /// After making a group or adding people: people who are not connections or followers are asked first.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Request to join sent to 1 person} other{Request to join sent to {count} people}}'**
  String groupInvitesSent(int count);

  /// No description provided for @notifyGroupInvite.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to a group'**
  String notifyGroupInvite(String name);

  /// No description provided for @notifySettingGroupInvites.
  ///
  /// In en, this message translates to:
  /// **'Group invites'**
  String get notifySettingGroupInvites;

  /// No description provided for @replySent.
  ///
  /// In en, this message translates to:
  /// **'Reply sent'**
  String get replySent;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
