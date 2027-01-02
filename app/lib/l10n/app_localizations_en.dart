// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ProCap';

  @override
  String get tabHome => 'Home';

  @override
  String get tabLearn => 'Learn';

  @override
  String get tabPlay => 'Play';

  @override
  String get tabChat => 'Chat';

  @override
  String get tabProfile => 'Profile';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'Phone setting';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get loginTitle => 'Enter your mobile number';

  @override
  String get loginSubtitle => 'We will send a 6-digit code by SMS.';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get getCode => 'Get code';

  @override
  String get codeTitle => 'Enter the code';

  @override
  String codeSentTo(String phone) {
    return 'Sent by SMS to $phone';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get continueButton => 'Continue';

  @override
  String get changeNumber => 'Change number';

  @override
  String get resendCode => 'Send the code again';

  @override
  String resendIn(int seconds) {
    return 'Send again in $seconds seconds';
  }

  @override
  String get codeSentAgain => 'New code sent';

  @override
  String get errorWrongCode =>
      'That code is not right. Check the SMS and try again.';

  @override
  String get errorTooManyTries =>
      'Too many tries. Please wait a few minutes and try again.';

  @override
  String get errorAccountClosed =>
      'This account was closed because it broke the ProCap rules three times.';

  @override
  String get errorNoInternet =>
      'No internet. Check your connection and try again.';

  @override
  String get errorGeneric => 'That didn\'t go through. Try again in a minute.';

  @override
  String get signOut => 'Sign out';

  @override
  String get starting => 'Getting your profile ready';

  @override
  String get profileUnavailable => 'We could not load your profile.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get onboardingTitle => 'Tell us about you';

  @override
  String get onboardingSubtitle =>
      'Other associates and companies will see this.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get choosePhoto => 'Upload from gallery';

  @override
  String get fullNameLabel => 'Your name';

  @override
  String get cityLabel => 'Your city';

  @override
  String get companyLabel => 'Company (optional)';

  @override
  String get confirmAdult => 'I am 18 years or older';

  @override
  String get demographicsTitle => 'Age and gender (optional)';

  @override
  String get demographicsReason =>
      'Helps us show you posts that people like you enjoy, until ProCap learns what you like. Only you can see this.';

  @override
  String get ageRangeLabel => 'Age';

  @override
  String get genderLabel => 'Gender';

  @override
  String get genderWoman => 'Female';

  @override
  String get genderMan => 'Male';

  @override
  String get genderOther => 'Other';

  @override
  String get photoNotSupported =>
      'This photo type is not supported. Please choose another photo.';

  @override
  String get cityJaipur => 'Jaipur';

  @override
  String get cityJodhpur => 'Jodhpur';

  @override
  String get cityUdaipur => 'Udaipur';

  @override
  String get cityKota => 'Kota';

  @override
  String get cityAjmer => 'Ajmer';

  @override
  String get cityBhiwadi => 'Bhiwadi';

  @override
  String get cityOther => 'Another city';

  @override
  String get privacyTitle => 'Your privacy';

  @override
  String get privacyIntro =>
      'You decide how ProCap uses your information. You can change this any time in Profile.';

  @override
  String get consentCoreTitle =>
      'I agree to ProCap keeping my profile and activity to run the app';

  @override
  String get consentCoreDetail =>
      'Needed to use ProCap: your profile, teams, points and rank. Your phone number is only for signing in and is never shown to anyone unless you choose.';

  @override
  String get privacyChoicesHeading => 'You choose';

  @override
  String get consentPersonalisedFeedTitle => 'Show me posts I will like';

  @override
  String get consentPersonalisedFeedDetail =>
      'Uses what you watch, like and search, and sometimes where you tap, to improve the app. If off, you see the newest posts.';

  @override
  String get consentAdTargetingTitle => 'Show ads that match my interests';

  @override
  String get consentAdTargetingDetail =>
      'Uses your interests, city and rank. If off, you still see ads, but not chosen for you.';

  @override
  String get consentLocationTitle => 'Show my area to my friends';

  @override
  String get consentLocationDetail =>
      'Friends are people you follow who follow you back. They see only your area, never your exact place, and only when you open the app.';

  @override
  String get consentChatAnalysisTitle => 'Let ProCap understand chat topics';

  @override
  String get consentChatAnalysisDetail =>
      'A computer looks for topics. No person reads your chats, and companies never see them.';

  @override
  String get consentRecruiterVisibilityTitle =>
      'Let companies find me for work';

  @override
  String get consentRecruiterVisibilityDetail =>
      'Companies see your profile, rank and certificates, never your phone number.';

  @override
  String get privacyChoices => 'Privacy choices';

  @override
  String get privacyCoreNote =>
      'To stop ProCap keeping your profile, delete your account.';

  @override
  String get choiceNotSaved => 'Your choice was not saved. Please try again.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get save => 'Save';

  @override
  String get settingsHeading => 'Settings';

  @override
  String get skillsLabel => 'Skills';

  @override
  String get addSkillLabel => 'Add a skill';

  @override
  String get addSkill => 'Add';

  @override
  String removeSkill(String skill) {
    return 'Remove $skill';
  }

  @override
  String get skillsLimit => 'You can add up to 10 skills.';

  @override
  String get educationLabel => 'Education (optional)';

  @override
  String get experienceLabel => 'Years in real estate (optional)';

  @override
  String experienceYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years in real estate',
      one: '1 year in real estate',
      zero: 'New to real estate',
    );
    return '$_temp0';
  }

  @override
  String educationValue(String education) {
    return 'Studied: $education';
  }

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileNotFound => 'This profile is not available.';

  @override
  String get getVerified => 'Get verified';

  @override
  String get verifyIntro =>
      'Add your RERA registration so companies and associates can trust your profile. The verified tick appears once our team has checked it.';

  @override
  String get reraNumberLabel => 'RERA registration number';

  @override
  String get reraNumberHint => 'For example RAJ/A/2019/1234';

  @override
  String get certificatePhoto => 'Photo of your RERA certificate';

  @override
  String get addCertificatePhoto => 'Add certificate photo';

  @override
  String get sendForReview => 'Send for review';

  @override
  String get verificationNone =>
      'Add your RERA number to get the verified tick';

  @override
  String get verificationPending =>
      'Waiting for review. We check within 2 working days.';

  @override
  String get verificationApproved => 'Verified';

  @override
  String get reraVerified => 'RERA verified';

  @override
  String verificationRejected(String reason) {
    return 'Not approved: $reason';
  }

  @override
  String get verificationTryAgain => 'Fix it and send again.';

  @override
  String get verificationSent => 'Sent for review';

  @override
  String get loading => 'Loading';

  @override
  String get writePost => 'Write a post';

  @override
  String get newPostHint => 'What do you want to share?';

  @override
  String get postButton => 'Post';

  @override
  String get posted => 'Posted';

  @override
  String get feedEmpty => 'No posts yet. Be the first to post!';

  @override
  String get like => 'Like';

  @override
  String get comment => 'Comment';

  @override
  String get comments => 'Comments';

  @override
  String likeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count likes',
      one: '1 like',
    );
    return '$_temp0';
  }

  @override
  String commentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
    );
    return '$_temp0';
  }

  @override
  String get commentsEmpty => 'No comments yet. Be the first to comment!';

  @override
  String get writeComment => 'Comment';

  @override
  String get sendButton => 'Send';

  @override
  String get reply => 'Reply';

  @override
  String replyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get cancelReply => 'Cancel reply';

  @override
  String viewReplies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View $count replies',
      one: 'View 1 reply',
    );
    return '$_temp0';
  }

  @override
  String get viewMoreReplies => 'View more replies';

  @override
  String get tagEmpty => 'No posts with this tag yet.';

  @override
  String get followingLabel => 'Following';

  @override
  String get yourStory => 'Your story';

  @override
  String get addToStory => 'Add to your story';

  @override
  String get profileAddStory => 'Add a story';

  @override
  String thoughtsSummary(int count, String more, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count$more thoughts',
      one: '1 thought',
    );
    return '$_temp0 · latest $date';
  }

  @override
  String thoughtsPosition(int index, String total) {
    return '$index of $total';
  }

  @override
  String get thoughtsAsList => 'List';

  @override
  String get thoughtsAsCards => 'Cards';

  @override
  String get thoughtsCreate => 'Create new';

  @override
  String get thoughtsSwipeHint => 'Swipe down for older thoughts';

  @override
  String get thoughtsSwipeBoth => 'Down for older, up for newer';

  @override
  String get thoughtsOldest => 'This is your oldest thought';

  @override
  String get thoughtOlder => 'Older thought';

  @override
  String get thoughtNewer => 'Newer thought';

  @override
  String get thoughtLabel => 'Thought';

  @override
  String sharePostText(String body, String author, String link) {
    return '$body\n\n$author on ProCap: $link';
  }

  @override
  String get sharePost => 'Share';

  @override
  String get storyPosted => 'Added to your story';

  @override
  String storyAgeMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String storyAgeHours(int hours) {
    return '${hours}h';
  }

  @override
  String storyOf(String name) {
    return '$name\'s story';
  }

  @override
  String storyViewedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Viewed by $count',
      one: 'Viewed by 1',
      zero: 'No views yet',
    );
    return '$_temp0';
  }

  @override
  String get storyNext => 'Next story';

  @override
  String get storyReplyHint => 'Send message…';

  @override
  String get storyYouReplied => 'You replied to their story';

  @override
  String get storyRepliedToYours => 'Replied to your story';

  @override
  String get storyNoViewsYet => 'No one has viewed this story yet.';

  @override
  String get storyDraw => 'Draw';

  @override
  String get storyText => 'Text';

  @override
  String get storyUndo => 'Undo';

  @override
  String get storyResizeText => 'Resize text';

  @override
  String get storySticker => 'Sticker';

  @override
  String get storyRemove => 'Remove';

  @override
  String get emoji => 'Emoji';

  @override
  String get storyStickersTab => 'Stickers';

  @override
  String get stickerOpenHouse => 'Open house';

  @override
  String get stickerSold => 'Sold';

  @override
  String get stickerNewListing => 'New listing';

  @override
  String get stickerPriceDrop => 'Price drop';

  @override
  String get stickerForRent => 'For rent';

  @override
  String get stickerSiteVisit => 'Site visit';

  @override
  String get stickerCallMe => 'Call me';

  @override
  String get stickerReadyToMove => 'Ready to move';

  @override
  String get storyShare => 'Share to story';

  @override
  String get storyDone => 'Done';

  @override
  String get storyTextHint => 'Type something';

  @override
  String get storyStyleClassic => 'Classic';

  @override
  String get storyStyleStrong => 'Strong';

  @override
  String get storyStyleNeon => 'Neon';

  @override
  String get storyStyleTypewriter => 'Typewriter';

  @override
  String get storyMarkerThin => 'Thin marker';

  @override
  String get storyMarkerMedium => 'Medium marker';

  @override
  String get storyMarkerThick => 'Thick marker';

  @override
  String get colourWhite => 'White';

  @override
  String get colourBlack => 'Black';

  @override
  String get colourLightBlue => 'Light blue';

  @override
  String get colourBlue => 'Blue';

  @override
  String get colourYellow => 'Yellow';

  @override
  String get colourRed => 'Red';

  @override
  String get colourGreen => 'Green';

  @override
  String get colourPink => 'Pink';

  @override
  String get colourPurple => 'Purple';

  @override
  String get addPhotos => 'Add photos';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String photoLimitReached(int count) {
    return '$count photos added (the most)';
  }

  @override
  String photoOfCount(int current, int total) {
    return 'Photo $current of $total';
  }

  @override
  String get postedJustNow => 'Just now';

  @override
  String postedMinutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String postedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String postedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get errorPostingTooFast =>
      'You are posting too fast. Wait a little and try again.';

  @override
  String get moreOptions => 'More';

  @override
  String get notInterested => 'Not interested';

  @override
  String get postHiddenFewerLikeThis =>
      'Hidden. You\'ll see fewer posts like this.';

  @override
  String get reportPost => 'Report post';

  @override
  String get reportComment => 'Report comment';

  @override
  String get reportWhy => 'Why are you reporting this?';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonScam => 'Fake or fraud';

  @override
  String get reportReasonAbuse => 'Abuse or hate';

  @override
  String get reportReasonAdult => 'Nudity or sexual';

  @override
  String get reportReasonOther => 'Something else';

  @override
  String get reportSent => 'Thanks. Our team will check it within 24 hours.';

  @override
  String get chatsEmpty =>
      'No chats yet. Open someone\'s profile and tap Message.';

  @override
  String get messageButton => 'Message';

  @override
  String get chatHint => 'Message';

  @override
  String get chatEmpty => 'No messages yet. Say hello!';

  @override
  String chatPreviewMine(String message) {
    return 'You: $message';
  }

  @override
  String get messageSending => 'Sending';

  @override
  String get messageSentLabel => 'Sent';

  @override
  String get messageNotSent => 'Not sent. Tap to try again.';

  @override
  String get chatPartnerGone => 'This account was deleted.';

  @override
  String get requestedButton => 'Requested';

  @override
  String get acceptButton => 'Accept';

  @override
  String get declineButton => 'Delete';

  @override
  String get followButton => 'Follow';

  @override
  String get followingButton => 'Following';

  @override
  String get companiesInYourCity => 'Companies in your city';

  @override
  String get noCityCompanies => 'No companies from your city yet.';

  @override
  String companyFollowers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count followers',
      one: '1 follower',
    );
    return '$_temp0';
  }

  @override
  String get companyProjects => 'Projects';

  @override
  String get companyNoProjects => 'No projects yet.';

  @override
  String get companyNotFound => 'This company is no longer on ProCap.';

  @override
  String get exploreCities => 'Explore cities';

  @override
  String get companiesTab => 'Companies';

  @override
  String get projectsTab => 'Projects';

  @override
  String get noCityProjects => 'No projects in this city yet.';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get addToPortfolio => 'Add to portfolio';

  @override
  String get removeFromPortfolio => 'Remove';

  @override
  String get portfolioRemoved => 'Removed from portfolio';

  @override
  String get portfolioProject => 'Project';

  @override
  String get portfolioAchievement => 'Achievement';

  @override
  String get portfolioTitleLabel => 'Name';

  @override
  String get portfolioYearLabel => 'Year (optional)';

  @override
  String get portfolioDetailLabel => 'A line about it (optional)';

  @override
  String get portfolioInvalid =>
      'Add a name, and a year like 2024 if you give one.';

  @override
  String get showMore => 'Show more';

  @override
  String get friendsMap => 'Friends map';

  @override
  String get friendsMapHint =>
      'See which area your friends are in, and let them see yours. Friends are people you follow who follow you back. Only an area about a kilometre wide is shared, never your exact place.';

  @override
  String get allowLocation => 'Allow location';

  @override
  String get noFriendsOnMap => 'None of your friends share their area yet.';

  @override
  String get hideMyArea => 'Hide my area from…';

  @override
  String get hiddenOnMap => 'Hidden from them';

  @override
  String get companyOffers => 'Offers and targets';

  @override
  String get offerIncentive => 'Incentive';

  @override
  String get offerTarget => 'Target';

  @override
  String offerTill(String date) {
    return 'Till $date';
  }

  @override
  String get imInButton => 'I\'m in';

  @override
  String get youAreInButton => 'You\'re in';

  @override
  String get requestsFromCompanies => 'Requests from companies';

  @override
  String get companyRequestsEmpty => 'No requests from companies.';

  @override
  String get requestDeleted => 'Request deleted';

  @override
  String notifyContactRequest(String name) {
    return '$name from a company sent you an offer. Tap to see it';
  }

  @override
  String get requestCancelled => 'Request cancelled';

  @override
  String get undo => 'Undo';

  @override
  String get myNetwork => 'My network';

  @override
  String get peopleYouMayKnow => 'People you may know';

  @override
  String get myFriends => 'Friends';

  @override
  String get noFriends =>
      'No friends yet. When you and someone follow each other, they show here.';

  @override
  String get noSuggestions => 'No suggestions right now.';

  @override
  String get errorStrangerChatLimit =>
      'You can start 5 chats with people who are not your friends. When you follow each other, you can chat freely.';

  @override
  String get reportMessage => 'Report message';

  @override
  String get messageDelivered => 'Delivered';

  @override
  String get messageRead => 'Read';

  @override
  String get newGroup => 'New group';

  @override
  String get groupName => 'Group name';

  @override
  String get createGroup => 'Create group';

  @override
  String get chooseMembers => 'Choose people';

  @override
  String get groupMembers => 'Members';

  @override
  String get groupAdmin => 'Admin';

  @override
  String get addPeople => 'Add people';

  @override
  String get removeFromGroup => 'Remove';

  @override
  String get leaveGroup => 'Leave group';

  @override
  String get addButton => 'Add';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String get someone => 'Someone';

  @override
  String notifyPostLiked(String name) {
    return '$name liked your post';
  }

  @override
  String notifyPostCommented(String name) {
    return '$name commented on your post';
  }

  @override
  String notifyCommentReplied(String name) {
    return '$name replied to your comment';
  }

  @override
  String notifyCommentLiked(String name) {
    return '$name liked your comment';
  }

  @override
  String get notifyGeneral => 'You have a new update';

  @override
  String get notifyContentRemoved =>
      'We removed something you shared because it broke the ProCap rules';

  @override
  String get notifyModerationWarning =>
      'Warning: something you shared broke the ProCap rules. Three warnings close your account';

  @override
  String get notifyVerificationApproved =>
      'You are RERA verified. Your tick now shows everywhere';

  @override
  String get notifyVerificationRejected =>
      'Your RERA check was not approved. Tap to see why and send again';

  @override
  String get notifySettingChatMessages => 'Chat messages';

  @override
  String get notifySettingMessagePreview => 'Show message text';

  @override
  String get notifySettingMessagePreviewHint =>
      'Off: the lock screen says only “New message”';

  @override
  String get notifySettingLikes => 'Likes on my posts';

  @override
  String get notifySettingComments => 'Comments on my posts';

  @override
  String get notifySettingReplies => 'Replies to my comments';

  @override
  String get notifySettingCommentLikes => 'Likes on my comments';

  @override
  String get sendPhoto => 'Photo';

  @override
  String get voiceButton => 'Voice';

  @override
  String get holdToRecord =>
      'Hold the Voice button while you speak, then let go to send.';

  @override
  String get releaseToSend => 'Let go to send';

  @override
  String get microphoneNeeded =>
      'Allow the microphone in your phone\'s settings to send voice messages.';

  @override
  String get chatPhoto => 'Photo';

  @override
  String get chatVoiceMessage => 'Voice message';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get groups => 'Groups';

  @override
  String get myGroups => 'My groups';

  @override
  String get noGroupsYet =>
      'You are not in any group yet. Join one below or create your own.';

  @override
  String groupsInCity(String city) {
    return 'Groups in $city';
  }

  @override
  String memberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String upvoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upvotes',
      one: '1 upvote',
    );
    return '$_temp0';
  }

  @override
  String replyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replies',
      one: '1 reply',
    );
    return '$_temp0';
  }

  @override
  String get newThread => 'New thread';

  @override
  String get addSubGroup => 'Add sub-group';

  @override
  String get joinGroup => 'Join group';

  @override
  String get joinToRead => 'Join the group to read and start threads.';

  @override
  String get noThreadsYet => 'No threads yet. Start the first one!';

  @override
  String get noRepliesYet => 'No replies yet.';

  @override
  String get replyPostedBelow => 'Reply posted. Scroll down to see it.';

  @override
  String get writeReply => 'Reply';

  @override
  String get groupDescription => 'About the group (optional)';

  @override
  String get threadTitle => 'Your question or topic';

  @override
  String get threadDetails => 'Details (optional)';

  @override
  String get errorRemovedFromGroup => 'An admin removed you from this group.';

  @override
  String get shareButton => 'Share';

  @override
  String get shareMyProfile => 'Share my profile';

  @override
  String get shareCardProfile => 'Real estate professional on ProCap';

  @override
  String get shareCardCertificate => 'Earned a certificate in';

  @override
  String get shareCardBadge => 'Unlocked the badge';

  @override
  String get shareCardScore => 'New score';

  @override
  String get shareCardFooter =>
      'Scan to see my profile. Get your own on ProCap.';

  @override
  String get shareCardMessage => 'See my ProCap profile:';

  @override
  String get showOnWebTitle => 'Show my profile on the web';

  @override
  String get showOnWebDetail =>
      'Anyone with your link sees your name, photo, city, company, skills and verified tick. Never your phone number.';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get deleteAccountWhat =>
      'Your profile, posts, comments, messages and followers disappear from ProCap at once.';

  @override
  String get deleteAccountUndo =>
      'Changed your mind? Sign in again within 30 days and restore everything. After 30 days it is gone for good.';

  @override
  String get accountDeletedTitle => 'You deleted your account';

  @override
  String accountDeletedDetail(String day) {
    return 'It will be removed for good on $day. Restore it to carry on where you left off.';
  }

  @override
  String get restoreAccount => 'Restore my account';

  @override
  String get downloadMyData => 'Download my data';

  @override
  String get dataExportMessage => 'My ProCap data';

  @override
  String get tabFeed => 'Feed';

  @override
  String get tabExplore => 'Explore';

  @override
  String get tabTours => 'Tours';

  @override
  String get tabGames => 'Games';

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get leaderboardPeopleYouFollow => 'people you follow';

  @override
  String get leaderboardEmpty =>
      'Play a level and follow people to see how you rank.';

  @override
  String leaderboardYourPlace(int rank, int stars) {
    return 'You are #$rank with $stars stars';
  }

  @override
  String gameStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get you => 'You';

  @override
  String get gamesSubtitle => 'Play, learn and compete with your network.';

  @override
  String get featuredGame => 'Featured';

  @override
  String get allGames => 'All games';

  @override
  String gameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games',
      one: '1 game',
    );
    return '$_temp0';
  }

  @override
  String get gameReadyToday => 'Today\'s level is ready';

  @override
  String get playGame => 'Play';

  @override
  String get moreGamesSoon => 'More games coming soon';

  @override
  String get realtyRush => 'Realty Rush';

  @override
  String get towerSort => 'Tower Sort';

  @override
  String get smashCity => 'Smash City';

  @override
  String get realtyRushPitch =>
      'Put the property photo back together before time runs out.';

  @override
  String gameStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String get gamePlayedToday => 'Played today. Come back tomorrow';

  @override
  String get create => 'Create';

  @override
  String get messages => 'Messages';

  @override
  String get nightMode => 'Night mode';

  @override
  String get dayMode => 'Day mode';

  @override
  String get lensMap => 'Map';

  @override
  String get lensCommunities => 'Communities';

  @override
  String get lensQa => 'Q&A';

  @override
  String get bytes => 'Bytes';

  @override
  String get dropByte => 'Drop a byte';

  @override
  String get dropByteHint => 'seen once, then gone';

  @override
  String get byteOpened => 'Opened';

  @override
  String get bytesEmpty => 'Bytes from people you follow show here';

  @override
  String get byteGone => 'This byte is gone. A byte opens only once.';

  @override
  String get byteDropped => 'Byte dropped. It disappears in 24 hours.';

  @override
  String get gridEmpty => 'No photos yet. Tap + to post the first one.';

  @override
  String get toursEmpty => 'No property tours yet.';

  @override
  String get tourVideoError =>
      'This video could not play. Check your internet.';

  @override
  String get tourPlay => 'Play video';

  @override
  String get tourPause => 'Pause video';

  @override
  String get nearbyListings => 'Listings';

  @override
  String get nearbyVisits => 'Visits';

  @override
  String get nearbyRentals => 'Rentals';

  @override
  String get addLocation => 'Add location';

  @override
  String get removeLocation => 'Remove location';

  @override
  String get placeAdded => 'Location added';

  @override
  String get placeHint =>
      'Type the area\'s name, or move the map to put the pin on the place. People see it to about 100 metres.';

  @override
  String get searchPlace => 'Search a place';

  @override
  String get placeNotFound =>
      'No place found with this name. Move the map to the place and type the name yourself.';

  @override
  String get placesCredit => 'Place names from OpenStreetMap';

  @override
  String get placeName => 'Area name (optional)';

  @override
  String get placeNameExample => 'Like Malviya Nagar';

  @override
  String get goToMyArea => 'Go to my area';

  @override
  String get placeNeedsLocation =>
      'Allow location on your phone, or move the map yourself.';

  @override
  String get placeKindQuestion => 'What is it? (optional)';

  @override
  String get placeKindListing => 'Listing';

  @override
  String get placeKindVisit => 'Site visit';

  @override
  String get placeKindRental => 'Rental';

  @override
  String get useThisPlace => 'Use this place';

  @override
  String get seePost => 'See post';

  @override
  String get postTitle => 'Post';

  @override
  String get nearbyEmpty => 'No postings near you yet.';

  @override
  String get nearbyNeedsLocation => 'Allow location to see postings near you.';

  @override
  String get askQuestion => 'Ask a question';

  @override
  String get ask => 'Ask';

  @override
  String get sortTop => 'Top';

  @override
  String get sortNew => 'New';

  @override
  String get sortUnsolved => 'Unsolved';

  @override
  String get all => 'All';

  @override
  String get topicReraLegal => 'RERA & legal';

  @override
  String get topicHomeLoans => 'Home loans';

  @override
  String get topicTaxesFees => 'Taxes & fees';

  @override
  String get topicRentals => 'Rentals';

  @override
  String get topicLand => 'Land';

  @override
  String get topicSociety => 'Society';

  @override
  String get solved => 'Solved';

  @override
  String get qaEmpty => 'No questions yet. Ask the first one!';

  @override
  String get questionTitleLabel => 'Your question';

  @override
  String get questionTitleError => 'Write at least 10 letters';

  @override
  String get questionDetailsLabel => 'More details (optional)';

  @override
  String get topicLabel => 'Topic';

  @override
  String get question => 'Question';

  @override
  String get writeAnswer => 'Answer';

  @override
  String get postAnswer => 'Answer';

  @override
  String get markSolved => 'Mark as solved';

  @override
  String get upvote => 'Upvote';

  @override
  String get saved => 'Saved';

  @override
  String nearbyCount(int count, int km) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count postings within $km km',
      one: '1 posting within $km km',
    );
    return '$_temp0';
  }

  @override
  String distanceKm(String km) {
    return '$km km away';
  }

  @override
  String answerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count answers',
      one: '1 answer',
      zero: 'No answers',
    );
    return '$_temp0';
  }

  @override
  String get headlineLabel => 'Headline (optional)';

  @override
  String get headlineHint => 'For example: Residential broker · Malviya Nagar';

  @override
  String get bioLabel => 'About you (optional)';

  @override
  String get savePost => 'Save';

  @override
  String get unsavePost => 'Remove from saved';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get profilePosts => 'Posts';

  @override
  String get profileThoughts => 'Thoughts';

  @override
  String get profileAchievements => 'Achievements';

  @override
  String get profilePostsEmpty =>
      'Your photo posts show here. Tap Create at the top to post one.';

  @override
  String get profileThoughtsEmpty => 'Your posts without photos show here.';

  @override
  String get personPostsEmpty => 'No photo posts yet.';

  @override
  String get personThoughtsEmpty => 'No thoughts yet.';

  @override
  String get savedEmpty =>
      'Nothing saved yet. Tap the bookmark on a post to keep it here.';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String unreadChats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread chats',
      one: '1 unread chat',
    );
    return '$_temp0';
  }

  @override
  String get allCaughtUp => 'All caught up';

  @override
  String get searchChats => 'Search people and chats';

  @override
  String get unread => 'Unread';

  @override
  String get noMatchingChats => 'No chats match.';

  @override
  String get yourBytes => 'Your bytes';

  @override
  String yourBytesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your bytes, $count live',
      one: 'Your bytes, 1 live',
    );
    return '$_temp0';
  }

  @override
  String byteHoursLeft(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours left',
      one: '1 hour left',
      zero: 'Under 1 hour left',
    );
    return '$_temp0';
  }

  @override
  String get myBytesEmpty =>
      'You haven\'t dropped any bytes yet. Others see each byte for 24 hours; you keep it here.';

  @override
  String get bytesLiveNow => 'Live now';

  @override
  String get bytesEarlier => 'Earlier';

  @override
  String get bytesEarlierNote => 'Only you can see these.';

  @override
  String bytesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes dropped. They disappear in 24 hours.',
      one: '1 byte dropped. It disappears in 24 hours.',
    );
    return '$_temp0';
  }

  @override
  String get search => 'Search';

  @override
  String bytesNew(int count) {
    return '$count new';
  }

  @override
  String yearsShort(int years) {
    return '$years yr';
  }

  @override
  String get experienceFigure => 'Experience';

  @override
  String get answersLabel => 'Answers';

  @override
  String get noMatchingPeople => 'Nobody matches.';

  @override
  String get chatSharedPost => 'Shared a post';

  @override
  String get sharedPostUnavailable => 'This post isn\'t available';

  @override
  String get shareNoteHint => 'Write a message…';

  @override
  String sharedPostBy(String name) {
    return '$name\'s post';
  }

  @override
  String get sendTo => 'Send to';

  @override
  String get shareToOtherApps => 'Share to other apps';

  @override
  String get shareNoPeople => 'Chat with or follow people to send them posts.';

  @override
  String get followersLabel => 'Followers';

  @override
  String get noFollowers => 'No followers yet.';

  @override
  String get noFollowing => 'Not following anyone yet.';

  @override
  String get exploreSubtitle => 'Photos from everyone on ProCap.';

  @override
  String get communitiesSubtitle =>
      'Groups for your area, your work and your questions.';

  @override
  String get createCommunity => 'Create a community';

  @override
  String get createCommunitySubtitle =>
      'Bring people together around an area, a topic or your work.';

  @override
  String get searchCommunities => 'Search communities';

  @override
  String get searchEverythingHint => 'Search people, companies, posts…';

  @override
  String get clearSearch => 'Clear';

  @override
  String get searchIntro =>
      'Find people, companies, communities, hashtags, questions and posts.';

  @override
  String get searchTypeMore => 'Type at least 3 letters.';

  @override
  String searchNothingFound(String query) {
    return 'Nothing found for “$query”.';
  }

  @override
  String get searchPeople => 'People';

  @override
  String get searchCompanies => 'Companies';

  @override
  String get searchHashtags => 'Hashtags';

  @override
  String get searchQuestions => 'Questions';

  @override
  String get searchPosts => 'Posts';

  @override
  String get yourCommunities => 'Your communities';

  @override
  String communitiesJoined(int count) {
    return '$count joined';
  }

  @override
  String get joinCommunityHint => 'Join a community to see it here.';

  @override
  String get noCommunitiesMatch => 'No communities match.';

  @override
  String communitiesInCity(String city) {
    return 'Communities in $city';
  }

  @override
  String get joinCommunity => 'Join';

  @override
  String get joinedCommunity => 'Joined';

  @override
  String leftCommunity(String name) {
    return 'You left $name';
  }

  @override
  String get startDiscussion => 'Start a discussion';

  @override
  String get discussions => 'Discussions';

  @override
  String get discussionsOrder => 'most upvoted first';

  @override
  String get noDiscussionsYet => 'No discussions yet. Start the first one.';

  @override
  String get joinToReadCommunity =>
      'Join to read the discussions and start your own.';

  @override
  String get communityPreview => 'Preview';

  @override
  String get communityName => 'Name';

  @override
  String get communityNameHint => 'For example, Vaishali Nagar resale';

  @override
  String get communityNamePlaceholder => 'Your community name';

  @override
  String get communityDescription => 'Description';

  @override
  String get communityDescriptionHint =>
      'What is this community for, and who should join?';

  @override
  String get createCommunityButton => 'Create community';

  @override
  String openCommunity(String name) {
    return 'Open $name';
  }

  @override
  String get editPost => 'Edit post';

  @override
  String get archivePost => 'Archive';

  @override
  String get deletePost => 'Delete';

  @override
  String get postArchived =>
      'Post archived. Only you can see it, in Settings → Archive.';

  @override
  String get postDeleted => 'Post deleted';

  @override
  String get showOnProfile => 'Show on profile';

  @override
  String get postBackOnProfile => 'Back on your profile';

  @override
  String get archive => 'Archive';

  @override
  String get archiveEmpty =>
      'Posts you archive show here. Only you can see them.';

  @override
  String get editedLabel => 'Edited';

  @override
  String get postCannotBeEdited => 'This post can\'t be edited any more.';

  @override
  String get levelsTitle => 'Levels';

  @override
  String levelName(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      '1': 'Naya Saathi',
      '2': 'Bronze',
      '3': 'Silver',
      '4': 'Gold',
      '5': 'Platinum',
      '6': 'Diamond',
      'other': 'Level $level',
    });
    return '$_temp0';
  }

  @override
  String levelNumber(int level) {
    return 'Level $level';
  }

  @override
  String pointsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String pointsToNext(int count, String name) {
    return '$count points to $name';
  }

  @override
  String get topLevelReached => 'You have reached the top level';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String streakBonusIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more days to the +50 bonus',
      one: '1 more day to the +50 bonus',
    );
    return '$_temp0';
  }

  @override
  String get streakBonusEarned => '+50 weekly bonus earned today';

  @override
  String longestStreak(int count) {
    return 'Longest: $count days';
  }

  @override
  String get noStreak => 'Post or play today to start a streak';

  @override
  String get allLevels => 'All levels';

  @override
  String levelStartsAt(int count) {
    return 'From $count points';
  }

  @override
  String get yourLevelNow => 'You are here';

  @override
  String get howToEarn => 'How to earn points';

  @override
  String get earnByPosting => 'Post something: +5, up to 3 a day';

  @override
  String get earnByLikes => 'A post liked by 5 people: +2';

  @override
  String get earnByGames => 'Clear a game level: +10';

  @override
  String get earnByStreak =>
      'Post or play every day: +5, and +50 on every 7th day';

  @override
  String get pointsHistory => 'Your points';

  @override
  String get seeAllPoints => 'See all points';

  @override
  String get noPointsYet =>
      'No points yet. Post or play a game to earn your first.';

  @override
  String pointSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'post': 'Posted',
      'postRemoved': 'Post removed',
      'postLiked': 'Post liked by 5 people',
      'gameLevel': 'Game level cleared',
      'streakDay': 'Daily streak',
      'streakWeek': '7-day streak bonus',
      'teamMember': 'Invited friend stayed active',
      'other': 'Points',
    });
    return '$_temp0';
  }

  @override
  String get badgesTitle => 'Badges';

  @override
  String badgeName(String badge) {
    String _temp0 = intl.Intl.selectLogic(badge, {
      'foundingMember': 'Founding Member',
      'firstPost': 'First post',
      'likedPost': 'Crowd favourite',
      'streak7': 'One-week streak',
      'streak30': 'One-month streak',
      'games10': 'Game player',
      'other': 'Badge',
    });
    return '$_temp0';
  }

  @override
  String badgeHowTo(String badge) {
    String _temp0 = intl.Intl.selectLogic(badge, {
      'foundingMember': 'One of the first 1,000 people on ProCap',
      'firstPost': 'Share your first post',
      'likedPost': 'Get 5 people to like a post',
      'streak7': 'Post or play 7 days in a row',
      'streak30': 'Post or play 30 days in a row',
      'games10': 'Clear 10 game levels',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String foundingMemberNumber(int number) {
    return 'No. $number';
  }

  @override
  String get badgeLocked => 'Not earned yet';

  @override
  String levelUpHeadline(String name) {
    return 'You reached $name!';
  }

  @override
  String get newBadgeHeadline => 'New badge!';

  @override
  String get celebrationDone => 'Done';

  @override
  String get levelReached => 'Reached';

  @override
  String levelUnlocks(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      '1': 'Everything in ProCap is open',
      '2': 'Your photo gets a Bronze ring',
      '3': 'Your photo gets a Silver ring',
      '4': 'Your photo gets a Gold ring',
      '5': 'You can sell your own courses',
      '6': 'A Diamond ring and a star on the city leaderboard',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get earnByTeam =>
      'Someone you invited is still active after a week: +50';

  @override
  String get cityLeaderboard => 'City leaderboard';

  @override
  String get leaderboardThisWeek => 'This week';

  @override
  String get leaderboardAllTime => 'All time';

  @override
  String get cityLeaderboardEmpty =>
      'No one in your city has points yet. Be the first.';

  @override
  String get leaderboardNotListed =>
      'You\'re not in the top 50 yet. Keep posting and playing.';

  @override
  String get leaderboardUpdated => 'Updated every hour';

  @override
  String get youLabel => 'You';

  @override
  String leaderboardPlace(int place) {
    return 'Place $place';
  }

  @override
  String get privateAccount => 'Private account';

  @override
  String get privateAccountHint =>
      'Only your followers see your posts, portfolio and tours.';

  @override
  String get privateProfileLocked =>
      'This account is private. Follow to see their posts.';

  @override
  String get followRequests => 'Follow requests';

  @override
  String get followRequestsEmpty => 'No follow requests';

  @override
  String notifyNewFollower(String name) {
    return '$name started following you';
  }

  @override
  String notifyFollowRequested(String name) {
    return '$name wants to follow you';
  }

  @override
  String notifyFollowAccepted(String name) {
    return '$name accepted your follow request';
  }

  @override
  String get notifySettingNewFollowers => 'New followers';

  @override
  String get notifySettingFollowAccepted => 'Follow requests accepted';

  @override
  String get profileTeam => 'Team';

  @override
  String get teamYou => 'You';

  @override
  String get teamYourLeader => 'Your leader';

  @override
  String get teamLeave => 'Leave team';

  @override
  String get teamLeft => 'You left the team';

  @override
  String get teamRemove => 'Remove from team';

  @override
  String get teamRemoved => 'Removed from your team';

  @override
  String get teamEmpty =>
      'No team yet. Open someone\'s profile and tap Add to team.';

  @override
  String get teamWhoSees => 'Who sees my team';

  @override
  String get teamOnlyMe => 'Only me';

  @override
  String get teamFollowers => 'Followers';

  @override
  String get teamEveryone => 'Everyone';

  @override
  String get teamInvitesHeading => 'Team invites';

  @override
  String teamInviteFrom(String name) {
    return '$name wants you in their team';
  }

  @override
  String get teamInviteDeclined => 'Invite declined';

  @override
  String get teamAdd => 'Add to team';

  @override
  String get teamInviteSent => 'Invite sent';

  @override
  String get teamInviteTakenBack => 'Invite taken back';

  @override
  String get teamJoin => 'Join their team';

  @override
  String get teamInYourTeam => 'In your team';

  @override
  String get errorTeamLoop => 'You can\'t join a team that is under you.';

  @override
  String notifyTeamInvite(String name) {
    return '$name wants to add you to their team';
  }

  @override
  String notifyTeamJoined(String name) {
    return '$name joined your team';
  }

  @override
  String get notifySettingTeamInvites => 'Team invites';

  @override
  String get notifySettingTeamJoined => 'New team members';

  @override
  String get teamMyTeam => 'My team';

  @override
  String get teamOnlyMeHint => 'Only you see your team';

  @override
  String get teamFollowersHint => 'People who follow you';

  @override
  String get teamEveryoneHint => 'Anyone on ProCap';

  @override
  String get teamShow => 'Show team';

  @override
  String get teamHide => 'Hide team';

  @override
  String get sponsoredLabel => 'Sponsored';

  @override
  String get boostInterested => 'I\'m interested';

  @override
  String get boostInterestSent => 'Interest sent';

  @override
  String boostInterestSentTo(String company) {
    return 'Sent to $company. They may contact you.';
  }

  @override
  String get boostPost => 'Boost post';

  @override
  String get boostWhoSees => 'Who sees it';

  @override
  String get boostAllCities => 'All cities';

  @override
  String get boostHowLong => 'How long';

  @override
  String boostDays(int days) {
    return '$days days';
  }

  @override
  String get boostBudget => 'Budget';

  @override
  String get boostReviewNote =>
      'BrickBytes checks every boost before it runs. No payment needed now.';

  @override
  String get boostAlreadyRunning =>
      'This post already has a boost waiting or running. See it in My boosts.';

  @override
  String get boostSend => 'Send for review';

  @override
  String get boostSent => 'Sent for review';

  @override
  String get myBoosts => 'My boosts';

  @override
  String get myBoostsEmpty =>
      'No boosts yet. Tap ••• on your post, then Boost post.';

  @override
  String get boostStatusPending => 'Waiting for review';

  @override
  String get boostStatusRunning => 'Running';

  @override
  String get boostStatusRejected => 'Not approved';

  @override
  String get boostStatusStopped => 'Stopped';

  @override
  String get boostStatusFinished => 'Finished';

  @override
  String get boostViews => 'Views';

  @override
  String get boostReach => 'People';

  @override
  String get boostClicks => 'Taps';

  @override
  String boostSpentOf(String spent, String budget) {
    return 'Spent $spent of $budget';
  }

  @override
  String get boostStop => 'Stop';

  @override
  String get boostStopped => 'Boost stopped';

  @override
  String get boostWhoSeesHint => 'Pick the people who will see your post.';

  @override
  String get boostMyCityHint => 'People in your city';

  @override
  String get boostAllCitiesHint => 'Everyone on ProCap';

  @override
  String get boostHowLongHint =>
      'It shows a little every day. Same money, more days.';

  @override
  String boostPerDayShort(String perDay) {
    return '$perDay a day';
  }

  @override
  String get boostBudgetHint => 'More money, more people see it.';

  @override
  String boostTimes(String views) {
    return '$views times';
  }

  @override
  String get boostYourPost => 'Your post';

  @override
  String get boostShownAbout => 'Shown about';

  @override
  String get boostHeroCaption => 'times in people\'s feeds';

  @override
  String boostPerDay(String perDay, int days) {
    return 'About $perDay a day for $days days';
  }

  @override
  String get consentVisitNamesTitle => 'Show my name when I visit profiles';

  @override
  String get consentVisitNamesDetail =>
      'People see you visited their profile, and you see who visited yours. Off: you visit without your name and see only how many visited.';

  @override
  String get insights => 'Insights';

  @override
  String insightsDays(int days) {
    return '$days days';
  }

  @override
  String get insightsProfileVisits => 'Profile visits';

  @override
  String get insightsReached => 'People reached';

  @override
  String get insightsEngagement => 'Likes, comments, shares';

  @override
  String get insightsFollowers => 'New followers';

  @override
  String insightsPercentVs(int percent, int days) {
    return '$percent% vs the $days days before';
  }

  @override
  String insightsSame(int days) {
    return 'Same as the $days days before';
  }

  @override
  String get insightsSameShort => 'No change';

  @override
  String insightsUpFrom(int before) {
    return 'Up from $before';
  }

  @override
  String insightsDownFrom(int before) {
    return 'Down from $before';
  }

  @override
  String get insightsMore => 'Up';

  @override
  String get insightsFewer => 'Down';

  @override
  String insightsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get insightsReactions => 'How people react';

  @override
  String get insightsReactionsEmpty =>
      'No likes, comments or shares in this time.';

  @override
  String get insightsReactionsPerDay => 'Likes, comments, shares per day';

  @override
  String get insightsInTotal => 'in total';

  @override
  String insightsPerHundred(int count) {
    return '$count likes, comments, shares or saves for every 100 people who saw it';
  }

  @override
  String insightsSeenBy(int people) {
    final intl.NumberFormat peopleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String peopleString = peopleNumberFormat.format(people);

    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: 'Seen by $peopleString people',
      one: 'Seen by 1 person',
    );
    return '$_temp0';
  }

  @override
  String get insightsFollowerGrowth => 'New followers, adding up';

  @override
  String get insightsWeekdays => 'Views by day of the week';

  @override
  String insightsBestWeekday(String day) {
    return 'Most people see your posts on $day';
  }

  @override
  String insightsSoFar(String count) {
    return '$count so far';
  }

  @override
  String get insightsReachSoon => 'Ready within an hour';

  @override
  String get insightsPerDay => 'Per day';

  @override
  String insightsBestDay(String count) {
    return 'Best day: $count';
  }

  @override
  String get insightsViewsPerDay => 'Post views per day';

  @override
  String get insightsTopPosts => 'Your best posts';

  @override
  String get insightsTopPostsEmpty =>
      'No posts in this time. Post something to see how it does.';

  @override
  String insightsTopPostLine(int reached, int likes, int comments, int shares) {
    return '$reached reached · $likes likes · $comments comments · $shares shares';
  }

  @override
  String get insightsPhotoPost => 'Photo post';

  @override
  String get insightsAudience => 'Who sees your posts';

  @override
  String get insightsAudienceEmpty =>
      'Shown once 5 or more people from one city or level see your posts.';

  @override
  String get insightsCities => 'Cities';

  @override
  String get insightsLevels => 'Levels';

  @override
  String insightsPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get insightsVisitors => 'Profile visitors';

  @override
  String get insightsVisitorsEmpty => 'No visitors in this time.';

  @override
  String insightsPrivateVisitors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more people visited without showing their name',
      one: '1 more person visited without showing their name',
    );
    return '$_temp0';
  }

  @override
  String insightsVisitorsHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count people visited your profile. Show your name when you visit to see who.',
      one: '1 person visited your profile. Show your name when you visit to see who.',
    );
    return '$_temp0';
  }

  @override
  String get insightsShowMyName => 'Show my name';

  @override
  String get postInsights => 'Post insights';

  @override
  String get insightsViews => 'Views';

  @override
  String get insightsLikes => 'Likes';

  @override
  String get insightsComments => 'Comments';

  @override
  String get insightsShares => 'Shares';

  @override
  String get insightsSaves => 'Saves';

  @override
  String insightsFromBoost(int views, int people) {
    return 'From your boost: $views views, $people people';
  }

  @override
  String get recordVideo => 'Record a video';

  @override
  String get chooseVideo => 'Video from gallery';

  @override
  String get videoTooLong =>
      'This video is longer than 60 seconds. Choose a shorter one.';

  @override
  String get videoTooBig => 'This video is too big. Record a shorter one.';

  @override
  String get addTour => 'Add tour';

  @override
  String get newTourTitle => 'New tour';

  @override
  String get videoTour => 'Video tour';

  @override
  String get tourPreparing => 'Getting your video ready…';

  @override
  String get tourPlaceLabel => 'Place';

  @override
  String get tourPlaceHint => 'For example, Vaishali Nagar';

  @override
  String get tourCaptionLabel => 'About this property';

  @override
  String get postTour => 'Post tour';

  @override
  String get postingTour => 'Posting…';

  @override
  String get tourPosted => 'Tour posted';

  @override
  String get chooseAnotherVideo => 'Choose another video';

  @override
  String videoLength(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get postingStory => 'Adding to your story…';

  @override
  String get photoPost => 'Photo post';

  @override
  String get photoPostHint => 'From your gallery';

  @override
  String get camera => 'Camera';

  @override
  String get cameraHint => 'Take a photo now';

  @override
  String get videoTourHint => 'Show a property, 60 sec';

  @override
  String get writePostHint => 'Share news or a tip';

  @override
  String get dropByteCreateHint => 'A photo that opens once, gone in 24 hours';

  @override
  String followRequestsFrom(String name, String others) {
    return '$name and $others others';
  }

  @override
  String get addVideoTitle => 'Add a video';

  @override
  String get addPhotoTitle => 'Add a photo';

  @override
  String get recordVideoHint => 'Up to 60 seconds';

  @override
  String get chooseVideoHint => 'A video saved on your phone';

  @override
  String get takePhotoHint => 'Use your camera now';

  @override
  String get byteShapeHint => 'Pick a frame for your byte';

  @override
  String get byteShapeBlob => 'Bubble';

  @override
  String get byteShapeStar => 'Star';

  @override
  String get byteShapeArch => 'Arch';

  @override
  String get byteShapeTicket => 'Ticket';

  @override
  String get byteShapeBurst => 'Burst';

  @override
  String get businessAccount => 'Business account';

  @override
  String get businessIntro =>
      'For developer companies. Send your company\'s details once. After we check them, you can recruit associates and run ads from the company dashboard.';

  @override
  String get businessNone => 'Register your company';

  @override
  String get businessPending =>
      'We\'re checking your details. We\'ll email you and tell you here.';

  @override
  String get businessApproved =>
      'Your company is verified. Open the company dashboard on a computer:';

  @override
  String get companyLegalName => 'Company\'s registered name';

  @override
  String get companyLegalNameHint => 'As on your GST registration';

  @override
  String get businessCity => 'City';

  @override
  String get gstNumberLabel => 'GST number';

  @override
  String get gstNumberHint => '15 letters and numbers, e.g. 08ABCDE1234F1Z5';

  @override
  String get reraDocumentPhoto => 'Photo of your RERA registration';

  @override
  String get registeredAddressLabel => 'Registered office address';

  @override
  String get registeredAddressHint => 'Same as on your GST registration';

  @override
  String get operatingAddressLabel => 'Office you work from (optional)';

  @override
  String get operatingAddressHint => 'Only if it\'s different';

  @override
  String get ownerNameLabel => 'Owner\'s name';

  @override
  String get ownerMobileLabel => 'Owner\'s mobile number';

  @override
  String get ownerEmailLabel => 'Email';

  @override
  String get ownerEmailHint => 'We\'ll email you when you\'re verified';

  @override
  String get businessSent => 'Sent. We\'ll check and email you.';

  @override
  String get copyLink => 'Copy link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get errorFillThisIn => 'Fill this in';

  @override
  String get errorGstFormat => 'Check the GST number: 15 letters and numbers';

  @override
  String get errorMobileFormat => 'Enter a 10-digit mobile number';

  @override
  String get errorEmailFormat => 'Check the email address';

  @override
  String get errorAddressShort => 'Write the full address';

  @override
  String get errorReraPhotoNeeded => 'Add a photo of your RERA registration';

  @override
  String get errorGstTaken =>
      'This GST number already has a ProCap business account.';

  @override
  String get errorAlreadyWaiting => 'Your details are already being checked.';

  @override
  String get errorTooManyToday => 'Too many tries today. Try again tomorrow.';

  @override
  String get notifyBusinessApproved =>
      'Your company is verified. Open the company dashboard to start.';

  @override
  String get notifyBusinessRejected =>
      'Your business details were not approved. Tap to see why.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orLabel => 'or';

  @override
  String get errorGoogleTaken =>
      'This Google account is already used by another ProCap account. Add it in Settings, then Email, with a code instead.';

  @override
  String get connectGoogle => 'Connect Google';

  @override
  String get connectGoogleHint => 'Sign in with Google next time';

  @override
  String get googleConnected => 'Google connected';

  @override
  String get loginWithPasswordTitle => 'Log in to ProCap';

  @override
  String get loginIdentifierLabel => 'Username, phone or email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get logIn => 'Log in';

  @override
  String get loginWithCode => 'Log in with a code instead';

  @override
  String get createNewAccount => 'Create new account';

  @override
  String get haveAccount => 'Already have an account? Log in';

  @override
  String get signupTitle => 'Create your account';

  @override
  String get signupSubtitle =>
      'We will send a 6-digit code to check it is you.';

  @override
  String get signupWithPhone => 'Phone';

  @override
  String get signupWithEmail => 'Email';

  @override
  String get emailLabel => 'Email';

  @override
  String emailCodeSentTo(String email) {
    return 'Enter the 6-digit code we sent to $email';
  }

  @override
  String get changeEmail => 'Change email';

  @override
  String get newAccountTitle => 'Pick a username and password';

  @override
  String get newAccountSubtitle => 'You will log in with these.';

  @override
  String get loginDetailsTitle => 'Set your username and password';

  @override
  String get loginDetailsSubtitle =>
      'Next time, log in with these instead of a code.';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameHint => '3–30 small letters, numbers, . or _';

  @override
  String get usernameFree => 'Available';

  @override
  String get createAccountButton => 'Create account';

  @override
  String get usernameSaved => 'Username saved';

  @override
  String get passwordSaved => 'Password changed';

  @override
  String get errorWrongLogin =>
      'Wrong username or password. Check them and try again.';

  @override
  String get errorUsernameTaken => 'That username is taken. Try another.';

  @override
  String get errorUsernameInvalid => 'Use 3–30 small letters, numbers, . or _';

  @override
  String get errorUsernameReserved =>
      'That username is not allowed. Try another.';

  @override
  String get errorUsernameTooSoon =>
      'You can change your username once every 14 days.';

  @override
  String get errorNumberFull =>
      'This number already has 3 accounts. Use another number or your email.';

  @override
  String get errorPasswordShort => 'Use at least 8 characters.';

  @override
  String get errorSmsNotReady =>
      'SMS codes are not ready yet. Sign up with your email or Google.';

  @override
  String get errorEmailInvalid => 'Check the email address.';

  @override
  String get errorSmsFailed =>
      'We could not send the SMS. Check the number and try again.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Reset your password';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your username, phone or email. We will send you a code.';

  @override
  String get resetCodeSentSms =>
      'We sent a code to the phone number on your account.';

  @override
  String get resetCodeSentEmail =>
      'We sent a code to the email on your account.';

  @override
  String get saveNewPassword => 'Save new password';

  @override
  String get resetChooseAccount =>
      'This number has more than one account. Which one?';

  @override
  String get resetAccountWithoutUsername => 'The account without a username';

  @override
  String get errorEmailFailed =>
      'We could not send the email. Try again in a few minutes.';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get errorPasswordsDontMatch => 'Passwords do not match';

  @override
  String get currentPasswordLabel => 'Current password';

  @override
  String get errorWrongCurrentPassword =>
      'That isn\'t your current password. Try again, or tap Forgot password?';

  @override
  String get lensCompanies => 'Companies';

  @override
  String get workWithUs => 'Work with us';

  @override
  String get associateRequested => 'Request sent';

  @override
  String get acceptInvite => 'Accept invite';

  @override
  String get declineInvite => 'Decline';

  @override
  String get youWorkHere => 'You work here';

  @override
  String get leaveCompanyTitle => 'Leave this company?';

  @override
  String get leaveCompanyBody =>
      'You will no longer be able to join its offers and targets.';

  @override
  String get leaveCompanyButton => 'Leave';

  @override
  String get associateJoined => 'You are now an associate';

  @override
  String get associateRequestSent => 'Request sent. The company will reply.';

  @override
  String get offerAssociatesOnly => 'Only for this company\'s associates';

  @override
  String notifyCompanyInvite(String name) {
    return '$name invited you to work with their company. Tap to see it';
  }

  @override
  String get chooseAccountTitle => 'Which account?';

  @override
  String get chooseAccountSubtitle =>
      'This Gmail has more than one ProCap account.';

  @override
  String get chooseAccountNew => 'Make a new account';

  @override
  String get addEmailTitle => 'Add your Gmail';

  @override
  String get addEmailSubtitle =>
      'We will send a code to it. Then you can sign in with this Gmail.';

  @override
  String emailCodeSent(String email) {
    return 'We sent a code to $email.';
  }

  @override
  String get addEmailButton => 'Add Gmail';

  @override
  String get emailAdded => 'Gmail added';

  @override
  String get errorEmailFull => 'This Gmail already has 3 ProCap accounts.';

  @override
  String get errorHasEmail => 'This account already has its own email.';

  @override
  String get errorSignInAgain => 'Sign in again to open this account.';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get coursesLockedTitle => 'Reach Platinum to unlock selling courses';

  @override
  String get coursesLockedBody =>
      'Teach other associates what you know and earn from it. Selling courses opens at level 5, Platinum.';

  @override
  String coursesPointsOf(int points, int goal) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);
    final intl.NumberFormat goalNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String goalString = goalNumberFormat.format(goal);

    return '$pointsString of $goalString points';
  }

  @override
  String coursesPointsLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString points to go',
      one: '1 point to go',
    );
    return '$_temp0';
  }

  @override
  String get coursesHowToEarn => 'See how to earn points';

  @override
  String get coursesIdeasLocked => 'What you could teach';

  @override
  String get coursesStudioTitle => 'You can sell courses';

  @override
  String get coursesStudioBody =>
      'You reached Platinum. Make a course from what you know, set its price and see who learns from it.';

  @override
  String get coursesCreate => 'Create a course';

  @override
  String get coursesYours => 'Your courses';

  @override
  String get coursesNoneYet => 'No courses yet. Your first course shows here.';

  @override
  String get coursesWhatUnlocks => 'What Platinum unlocks';

  @override
  String get coursesPerkCreate => 'Make courses with video lessons and a test';

  @override
  String get coursesPerkPrice => 'Set your own price';

  @override
  String get coursesPerkStudents =>
      'See your students, their scores and what you earn';

  @override
  String get coursesIdeas => 'Ideas to teach';

  @override
  String get coursesIdeaRera => 'RERA basics for new associates';

  @override
  String get coursesIdeaLoans => 'Home loans, step by step';

  @override
  String get coursesIdeaSiteVisit => 'Running a great site visit';

  @override
  String get coursesIdeaClosing => 'From first call to closing';

  @override
  String get coursesIdeaPapers => 'Property papers made simple';

  @override
  String get coursesIdeaPlots => 'Plots and land: what to check';

  @override
  String get coursesIdeaPricing => 'Pricing a property right';

  @override
  String get coursesIdeaSocial => 'Selling on WhatsApp and Instagram';

  @override
  String get coursesIdeaRental => 'Renting out homes and shops';

  @override
  String coursesLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String get newCourseTitle => 'New course';

  @override
  String get courseCoverAdd => 'Add a cover photo';

  @override
  String get courseNameLabel => 'Course name';

  @override
  String get courseAboutLabel => 'What people will learn';

  @override
  String get coursePriceLabel => 'Price';

  @override
  String get coursePriceHelper => '0 makes it free';

  @override
  String get coursePriceTooHigh => 'At most ₹50,000';

  @override
  String get courseLessonsHeading => 'Lessons';

  @override
  String get courseLessonsHint =>
      'Add a video for each lesson, up to 5 minutes, and give it a name.';

  @override
  String get courseLessonTooLong =>
      'This video is longer than 5 minutes. Choose a shorter one.';

  @override
  String get courseAddLesson => 'Add a lesson';

  @override
  String get coursePreparingVideo => 'Getting the video ready…';

  @override
  String courseLessonName(int number) {
    return 'Lesson $number name';
  }

  @override
  String get courseRemoveLesson => 'Remove lesson';

  @override
  String get courseNotReady =>
      'Add a cover, a name, what people will learn and at least one named lesson.';

  @override
  String get courseSend => 'Send for approval';

  @override
  String get courseSending => 'Sending…';

  @override
  String get courseSent =>
      'Sent for approval. We\'ll tell you when the ProCap team has checked it.';

  @override
  String get courseFree => 'Free';

  @override
  String coursePrice(int rupees) {
    final intl.NumberFormat rupeesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String rupeesString = rupeesNumberFormat.format(rupees);

    return '₹$rupeesString';
  }

  @override
  String get coursesNoneApproved =>
      'No courses yet. Approved courses from Platinum members show here.';

  @override
  String get courseNotFound => 'This course is not available.';

  @override
  String get courseBuyingSoon =>
      'Buying courses is coming soon. Until then, only free courses play.';

  @override
  String get courseWaiting => 'Waiting for approval by the ProCap team';

  @override
  String get courseLive => 'Approved: live in Explore';

  @override
  String courseRejected(String reason) {
    return 'Not approved: $reason';
  }

  @override
  String get notifyCourseApproved =>
      'Your course was approved. It is now live in Explore.';

  @override
  String get notifyCourseRejected =>
      'Your course was not approved. Tap to see why.';

  @override
  String nearbyRadius(int km) {
    return '$km km';
  }

  @override
  String get searchPeopleByName => 'Search anyone by name';

  @override
  String get searchNoPeople => 'Nobody found by that name';

  @override
  String get groupInvites => 'Group invites';

  @override
  String groupInviteFrom(String name) {
    return '$name invited you';
  }

  @override
  String get groupInviteJoin => 'Join';

  @override
  String get groupInviteDecline => 'Decline';

  @override
  String get groupInviteDeclined => 'Invite declined';

  @override
  String get groupInvitesEmpty => 'No group invites right now';

  @override
  String groupInvitesSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Request to join sent to $count people',
      one: 'Request to join sent to 1 person',
    );
    return '$_temp0';
  }

  @override
  String notifyGroupInvite(String name) {
    return '$name invited you to a group';
  }

  @override
  String get notifySettingGroupInvites => 'Group invites';

  @override
  String get replySent => 'Reply sent';
}
