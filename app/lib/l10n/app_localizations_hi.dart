// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'ProCap';

  @override
  String get tabHome => 'होम';

  @override
  String get tabLearn => 'सीखें';

  @override
  String get tabPlay => 'खेलें';

  @override
  String get tabChat => 'चैट';

  @override
  String get tabProfile => 'प्रोफ़ाइल';

  @override
  String get appearance => 'दिखावट';

  @override
  String get themeSystem => 'फ़ोन की सेटिंग';

  @override
  String get themeLight => 'हल्का';

  @override
  String get themeDark => 'गहरा';

  @override
  String get loginTitle => 'अपना मोबाइल नंबर डालें';

  @override
  String get loginSubtitle => 'हम SMS से 6 अंकों का कोड भेजेंगे।';

  @override
  String get phoneLabel => 'मोबाइल नंबर';

  @override
  String get getCode => 'कोड पाएँ';

  @override
  String get codeTitle => 'कोड डालें';

  @override
  String codeSentTo(String phone) {
    return '$phone पर SMS से भेजा गया';
  }

  @override
  String get codeLabel => '6 अंकों का कोड';

  @override
  String get continueButton => 'आगे बढ़ें';

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get resendCode => 'कोड फिर से भेजें';

  @override
  String resendIn(int seconds) {
    return '$seconds सेकंड में फिर से भेजें';
  }

  @override
  String get codeSentAgain => 'नया कोड भेजा गया';

  @override
  String get errorWrongCode =>
      'यह कोड सही नहीं है। SMS देखें और फिर से कोशिश करें।';

  @override
  String get errorTooManyTries =>
      'बहुत बार कोशिश हो गई। कुछ मिनट रुककर फिर से कोशिश करें।';

  @override
  String get errorAccountClosed =>
      'ProCap के नियम तीन बार तोड़ने की वजह से यह अकाउंट बंद कर दिया गया है।';

  @override
  String get errorNoInternet =>
      'इंटरनेट नहीं है। कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get errorGeneric => 'यह पूरा नहीं हुआ। एक मिनट बाद फिर से कोशिश करें।';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get starting => 'आपकी प्रोफ़ाइल तैयार हो रही है';

  @override
  String get profileUnavailable => 'आपकी प्रोफ़ाइल लोड नहीं हो पाई।';

  @override
  String get tryAgain => 'फिर से कोशिश करें';

  @override
  String get onboardingTitle => 'अपने बारे में बताएँ';

  @override
  String get onboardingSubtitle => 'दूसरे एसोसिएट और कंपनियाँ यह देखेंगे।';

  @override
  String get addPhoto => 'फ़ोटो जोड़ें';

  @override
  String get changePhoto => 'फ़ोटो बदलें';

  @override
  String get takePhoto => 'फ़ोटो खींचें';

  @override
  String get choosePhoto => 'गैलरी से अपलोड करें';

  @override
  String get fullNameLabel => 'आपका नाम';

  @override
  String get cityLabel => 'आपका शहर';

  @override
  String get companyLabel => 'कंपनी (ज़रूरी नहीं)';

  @override
  String get confirmAdult => 'मेरी उम्र 18 साल या उससे ज़्यादा है';

  @override
  String get demographicsTitle => 'उम्र और लिंग (अपनी मर्ज़ी से)';

  @override
  String get demographicsReason =>
      'जब तक ProCap आपकी पसंद नहीं सीख लेता, इससे हम आपको वो पोस्ट दिखाते हैं जो आपके जैसे लोगों को पसंद आती हैं। इसे सिर्फ़ आप देख सकते हैं।';

  @override
  String get ageRangeLabel => 'उम्र';

  @override
  String get genderLabel => 'लिंग';

  @override
  String get genderWoman => 'महिला';

  @override
  String get genderMan => 'पुरुष';

  @override
  String get genderOther => 'अन्य';

  @override
  String get photoNotSupported =>
      'यह फ़ोटो नहीं चल सकती। कोई दूसरी फ़ोटो चुनें।';

  @override
  String get cityJaipur => 'जयपुर';

  @override
  String get cityJodhpur => 'जोधपुर';

  @override
  String get cityUdaipur => 'उदयपुर';

  @override
  String get cityKota => 'कोटा';

  @override
  String get cityAjmer => 'अजमेर';

  @override
  String get cityBhiwadi => 'भिवाड़ी';

  @override
  String get cityOther => 'कोई दूसरा शहर';

  @override
  String get privacyTitle => 'आपकी प्राइवेसी';

  @override
  String get privacyIntro =>
      'ProCap आपकी जानकारी कैसे इस्तेमाल करे, यह आप तय करते हैं। प्रोफ़ाइल में जाकर इसे कभी भी बदल सकते हैं।';

  @override
  String get consentCoreTitle =>
      'मैं ऐप चलाने के लिए ProCap को अपनी प्रोफ़ाइल और गतिविधि रखने की अनुमति देता/देती हूँ';

  @override
  String get consentCoreDetail =>
      'ProCap इस्तेमाल करने के लिए ज़रूरी: आपकी प्रोफ़ाइल, टीमें, पॉइंट और रैंक। आपका फ़ोन नंबर सिर्फ़ साइन इन के लिए है, आपकी मर्ज़ी के बिना किसी को नहीं दिखेगा।';

  @override
  String get privacyChoicesHeading => 'आपकी पसंद';

  @override
  String get consentPersonalisedFeedTitle => 'मुझे मेरी पसंद की पोस्ट दिखाएँ';

  @override
  String get consentPersonalisedFeedDetail =>
      'आप क्या देखते, लाइक करते और खोजते हैं, और कभी-कभी कहाँ टैप करते हैं, उसका इस्तेमाल ऐप बेहतर बनाने में होता है। बंद करने पर सबसे नई पोस्ट दिखेंगी।';

  @override
  String get consentAdTargetingTitle => 'मेरी रुचि के विज्ञापन दिखाएँ';

  @override
  String get consentAdTargetingDetail =>
      'आपकी रुचि, शहर और रैंक का इस्तेमाल होता है। बंद करने पर भी विज्ञापन दिखेंगे, पर आपके लिए चुने हुए नहीं।';

  @override
  String get consentLocationTitle => 'मेरे दोस्तों को मेरा इलाका दिखाएँ';

  @override
  String get consentLocationDetail =>
      'दोस्त वे हैं जिन्हें आप फ़ॉलो करते हैं और जो आपको भी फ़ॉलो करते हैं। उन्हें सिर्फ़ आपका इलाका दिखता है, सही जगह कभी नहीं, और सिर्फ़ जब आप ऐप खोलें।';

  @override
  String get consentChatAnalysisTitle => 'ProCap को चैट के विषय समझने दें';

  @override
  String get consentChatAnalysisDetail =>
      'कंप्यूटर सिर्फ़ विषय पहचानता है। कोई इंसान आपकी चैट नहीं पढ़ता, और कंपनियाँ इन्हें कभी नहीं देखतीं।';

  @override
  String get consentRecruiterVisibilityTitle =>
      'कंपनियों को काम के लिए मुझे ढूँढने दें';

  @override
  String get consentRecruiterVisibilityDetail =>
      'कंपनियाँ आपकी प्रोफ़ाइल, रैंक और सर्टिफ़िकेट देखती हैं, आपका फ़ोन नंबर कभी नहीं।';

  @override
  String get privacyChoices => 'प्राइवेसी की पसंद';

  @override
  String get privacyCoreNote =>
      'ProCap से अपनी प्रोफ़ाइल हटवाने के लिए अपना अकाउंट डिलीट करें।';

  @override
  String get choiceNotSaved => 'आपकी पसंद सेव नहीं हुई। फिर से कोशिश करें।';

  @override
  String get editProfile => 'प्रोफ़ाइल बदलें';

  @override
  String get save => 'सेव करें';

  @override
  String get settingsHeading => 'सेटिंग';

  @override
  String get skillsLabel => 'हुनर';

  @override
  String get addSkillLabel => 'हुनर जोड़ें';

  @override
  String get addSkill => 'जोड़ें';

  @override
  String removeSkill(String skill) {
    return '$skill हटाएँ';
  }

  @override
  String get skillsLimit => 'आप ज़्यादा से ज़्यादा 10 हुनर जोड़ सकते हैं।';

  @override
  String get educationLabel => 'पढ़ाई (ज़रूरी नहीं)';

  @override
  String get experienceLabel => 'रियल एस्टेट में कितने साल (ज़रूरी नहीं)';

  @override
  String experienceYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'रियल एस्टेट में $years साल',
      one: 'रियल एस्टेट में 1 साल',
      zero: 'रियल एस्टेट में नए',
    );
    return '$_temp0';
  }

  @override
  String educationValue(String education) {
    return 'पढ़ाई: $education';
  }

  @override
  String get profileSaved => 'प्रोफ़ाइल सेव हो गई';

  @override
  String get profileNotFound => 'यह प्रोफ़ाइल उपलब्ध नहीं है।';

  @override
  String get getVerified => 'वेरिफ़ाई करवाएँ';

  @override
  String get verifyIntro =>
      'अपना RERA रजिस्ट्रेशन जोड़ें ताकि कंपनियाँ और एसोसिएट आपकी प्रोफ़ाइल पर भरोसा कर सकें। हमारी टीम के जाँचने के बाद वेरिफ़ाइड का निशान दिखेगा।';

  @override
  String get reraNumberLabel => 'RERA रजिस्ट्रेशन नंबर';

  @override
  String get reraNumberHint => 'जैसे RAJ/A/2019/1234';

  @override
  String get certificatePhoto => 'आपके RERA सर्टिफ़िकेट की फ़ोटो';

  @override
  String get addCertificatePhoto => 'सर्टिफ़िकेट की फ़ोटो जोड़ें';

  @override
  String get sendForReview => 'जाँच के लिए भेजें';

  @override
  String get verificationNone =>
      'वेरिफ़ाइड निशान पाने के लिए अपना RERA नंबर जोड़ें';

  @override
  String get verificationPending =>
      'जाँच बाकी है। हम 2 कामकाजी दिनों में जाँचते हैं।';

  @override
  String get verificationApproved => 'वेरिफ़ाइड';

  @override
  String get reraVerified => 'RERA वेरिफ़ाइड';

  @override
  String verificationRejected(String reason) {
    return 'मंज़ूर नहीं हुआ: $reason';
  }

  @override
  String get verificationTryAgain => 'ठीक करके फिर से भेजें।';

  @override
  String get verificationSent => 'जाँच के लिए भेज दिया';

  @override
  String get loading => 'लोड हो रहा है';

  @override
  String get writePost => 'पोस्ट लिखें';

  @override
  String get newPostHint => 'आप क्या शेयर करना चाहते हैं?';

  @override
  String get postButton => 'पोस्ट करें';

  @override
  String get posted => 'पोस्ट हो गई';

  @override
  String get feedEmpty => 'अभी कोई पोस्ट नहीं है। सबसे पहले आप पोस्ट करें!';

  @override
  String get like => 'लाइक';

  @override
  String get comment => 'कमेंट';

  @override
  String get comments => 'कमेंट';

  @override
  String likeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लाइक',
      one: '1 लाइक',
    );
    return '$_temp0';
  }

  @override
  String commentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कमेंट',
      one: '1 कमेंट',
    );
    return '$_temp0';
  }

  @override
  String get commentsEmpty => 'अभी कोई कमेंट नहीं है। सबसे पहले आप कमेंट करें!';

  @override
  String get writeComment => 'कमेंट';

  @override
  String get sendButton => 'भेजें';

  @override
  String get reply => 'जवाब दें';

  @override
  String replyingTo(String name) {
    return '$name को जवाब';
  }

  @override
  String get cancelReply => 'जवाब रद्द करें';

  @override
  String viewReplies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जवाब देखें',
      one: '1 जवाब देखें',
    );
    return '$_temp0';
  }

  @override
  String get viewMoreReplies => 'और जवाब देखें';

  @override
  String get tagEmpty => 'इस टैग वाली अभी कोई पोस्ट नहीं है।';

  @override
  String get followingLabel => 'फ़ॉलोइंग';

  @override
  String get yourStory => 'आपकी स्टोरी';

  @override
  String get addToStory => 'अपनी स्टोरी में जोड़ें';

  @override
  String get profileAddStory => 'स्टोरी जोड़ें';

  @override
  String thoughtsSummary(int count, String more, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count$more विचार',
      one: '1 विचार',
    );
    return '$_temp0 · सबसे नया $date';
  }

  @override
  String thoughtsPosition(int index, String total) {
    return '$total में से $index';
  }

  @override
  String get thoughtsAsList => 'सूची';

  @override
  String get thoughtsAsCards => 'कार्ड';

  @override
  String get thoughtsCreate => 'नया लिखें';

  @override
  String get thoughtsSwipeHint => 'पुराने विचारों के लिए नीचे खींचें';

  @override
  String get thoughtsSwipeBoth => 'नीचे पुराने, ऊपर नए';

  @override
  String get thoughtsOldest => 'यह आपका सबसे पुराना विचार है';

  @override
  String get thoughtOlder => 'पुराना विचार';

  @override
  String get thoughtNewer => 'नया विचार';

  @override
  String get thoughtLabel => 'विचार';

  @override
  String sharePostText(String body, String author, String link) {
    return '$body\n\nProCap पर $author: $link';
  }

  @override
  String get sharePost => 'शेयर करें';

  @override
  String get storyPosted => 'आपकी स्टोरी में जुड़ गया';

  @override
  String storyAgeMinutes(int minutes) {
    return '$minutes मि';
  }

  @override
  String storyAgeHours(int hours) {
    return '$hours घं';
  }

  @override
  String storyOf(String name) {
    return '$name की स्टोरी';
  }

  @override
  String storyViewedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ने देखा',
      zero: 'अभी कोई व्यू नहीं',
    );
    return '$_temp0';
  }

  @override
  String get storyNext => 'अगली स्टोरी';

  @override
  String get storyReplyHint => 'मैसेज भेजें…';

  @override
  String get storyYouReplied => 'आपने इनकी स्टोरी का जवाब दिया';

  @override
  String get storyRepliedToYours => 'आपकी स्टोरी का जवाब दिया';

  @override
  String get storyNoViewsYet => 'इस स्टोरी को अभी किसी ने नहीं देखा।';

  @override
  String get storyDraw => 'ड्रॉ करें';

  @override
  String get storyText => 'टेक्स्ट';

  @override
  String get storyUndo => 'वापस लें';

  @override
  String get storyResizeText => 'साइज़ बदलें';

  @override
  String get storySticker => 'स्टिकर';

  @override
  String get storyRemove => 'हटाएँ';

  @override
  String get emoji => 'इमोजी';

  @override
  String get storyStickersTab => 'स्टिकर';

  @override
  String get stickerOpenHouse => 'ओपन हाउस';

  @override
  String get stickerSold => 'बिक गया';

  @override
  String get stickerNewListing => 'नई लिस्टिंग';

  @override
  String get stickerPriceDrop => 'दाम घटे';

  @override
  String get stickerForRent => 'किराये के लिए';

  @override
  String get stickerSiteVisit => 'साइट विज़िट';

  @override
  String get stickerCallMe => 'कॉल करें';

  @override
  String get stickerReadyToMove => 'रहने को तैयार';

  @override
  String get storyShare => 'स्टोरी में शेयर करें';

  @override
  String get storyDone => 'हो गया';

  @override
  String get storyTextHint => 'कुछ लिखें';

  @override
  String get storyStyleClassic => 'सादा';

  @override
  String get storyStyleStrong => 'बोल्ड';

  @override
  String get storyStyleNeon => 'नियॉन';

  @override
  String get storyStyleTypewriter => 'टाइपराइटर';

  @override
  String get storyMarkerThin => 'पतला मार्कर';

  @override
  String get storyMarkerMedium => 'मध्यम मार्कर';

  @override
  String get storyMarkerThick => 'मोटा मार्कर';

  @override
  String get colourWhite => 'सफ़ेद';

  @override
  String get colourBlack => 'काला';

  @override
  String get colourLightBlue => 'हल्का नीला';

  @override
  String get colourBlue => 'नीला';

  @override
  String get colourYellow => 'पीला';

  @override
  String get colourRed => 'लाल';

  @override
  String get colourGreen => 'हरा';

  @override
  String get colourPink => 'गुलाबी';

  @override
  String get colourPurple => 'बैंगनी';

  @override
  String get addPhotos => 'फ़ोटो जोड़ें';

  @override
  String get removePhoto => 'फ़ोटो हटाएँ';

  @override
  String photoLimitReached(int count) {
    return '$count फ़ोटो जुड़ गईं (सबसे ज़्यादा)';
  }

  @override
  String photoOfCount(int current, int total) {
    return 'फ़ोटो $current / $total';
  }

  @override
  String get postedJustNow => 'अभी-अभी';

  @override
  String postedMinutesAgo(int minutes) {
    return '$minutes मिनट पहले';
  }

  @override
  String postedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours घंटे पहले',
      one: '1 घंटा पहले',
    );
    return '$_temp0';
  }

  @override
  String postedDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिन पहले',
      one: '1 दिन पहले',
    );
    return '$_temp0';
  }

  @override
  String get errorPostingTooFast =>
      'आप बहुत जल्दी-जल्दी पोस्ट कर रहे हैं। थोड़ा रुककर फिर से कोशिश करें।';

  @override
  String get moreOptions => 'और';

  @override
  String get notInterested => 'दिलचस्पी नहीं';

  @override
  String get postHiddenFewerLikeThis => 'छिपा दिया। ऐसी पोस्ट कम दिखेंगी।';

  @override
  String get reportPost => 'पोस्ट की शिकायत करें';

  @override
  String get reportComment => 'कमेंट की शिकायत करें';

  @override
  String get reportWhy => 'आप इसकी शिकायत क्यों कर रहे हैं?';

  @override
  String get reportReasonSpam => 'स्पैम';

  @override
  String get reportReasonScam => 'नकली या धोखा';

  @override
  String get reportReasonAbuse => 'गाली या नफ़रत';

  @override
  String get reportReasonAdult => 'अश्लील';

  @override
  String get reportReasonOther => 'कुछ और';

  @override
  String get reportSent => 'धन्यवाद। हमारी टीम 24 घंटे में इसे जाँचेगी।';

  @override
  String get chatsEmpty =>
      'अभी कोई चैट नहीं है। किसी की प्रोफ़ाइल खोलें और मैसेज दबाएँ।';

  @override
  String get messageButton => 'मैसेज';

  @override
  String get chatHint => 'मैसेज';

  @override
  String get chatEmpty => 'अभी कोई मैसेज नहीं है। नमस्ते बोलिए!';

  @override
  String chatPreviewMine(String message) {
    return 'आप: $message';
  }

  @override
  String get messageSending => 'भेजा जा रहा है';

  @override
  String get messageSentLabel => 'भेज दिया';

  @override
  String get messageNotSent => 'नहीं भेजा गया। फिर से भेजने के लिए दबाएँ।';

  @override
  String get chatPartnerGone => 'यह अकाउंट डिलीट हो चुका है।';

  @override
  String get requestedButton => 'रिक्वेस्ट भेजी';

  @override
  String get acceptButton => 'मंज़ूर करें';

  @override
  String get declineButton => 'हटाएँ';

  @override
  String get followButton => 'फ़ॉलो करें';

  @override
  String get followingButton => 'फ़ॉलो कर रहे हैं';

  @override
  String get companiesInYourCity => 'आपके शहर की कंपनियाँ';

  @override
  String get noCityCompanies => 'आपके शहर की अभी कोई कंपनी नहीं है।';

  @override
  String companyFollowers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ॉलोअर',
      one: '1 फ़ॉलोअर',
    );
    return '$_temp0';
  }

  @override
  String get companyProjects => 'प्रोजेक्ट';

  @override
  String get companyNoProjects => 'अभी कोई प्रोजेक्ट नहीं।';

  @override
  String get companyNotFound => 'यह कंपनी अब ProCap पर नहीं है।';

  @override
  String get exploreCities => 'शहर देखें';

  @override
  String get companiesTab => 'कंपनियाँ';

  @override
  String get projectsTab => 'प्रोजेक्ट';

  @override
  String get noCityProjects => 'इस शहर में अभी कोई प्रोजेक्ट नहीं।';

  @override
  String get portfolio => 'पोर्टफ़ोलियो';

  @override
  String get addToPortfolio => 'पोर्टफ़ोलियो में जोड़ें';

  @override
  String get removeFromPortfolio => 'हटाएँ';

  @override
  String get portfolioRemoved => 'पोर्टफ़ोलियो से हटा दिया';

  @override
  String get portfolioProject => 'प्रोजेक्ट';

  @override
  String get portfolioAchievement => 'उपलब्धि';

  @override
  String get portfolioTitleLabel => 'नाम';

  @override
  String get portfolioYearLabel => 'साल (ज़रूरी नहीं)';

  @override
  String get portfolioDetailLabel => 'इसके बारे में एक लाइन (ज़रूरी नहीं)';

  @override
  String get portfolioInvalid => 'नाम लिखें, और साल दें तो 2024 जैसा लिखें।';

  @override
  String get showMore => 'और दिखाएँ';

  @override
  String get friendsMap => 'दोस्तों का मैप';

  @override
  String get friendsMapHint =>
      'देखें आपके दोस्त किस इलाके में हैं, और उन्हें अपना इलाका दिखाएँ। दोस्त वे हैं जिन्हें आप फ़ॉलो करते हैं और जो आपको भी फ़ॉलो करते हैं। सिर्फ़ लगभग एक किलोमीटर का इलाका दिखता है, आपकी सही जगह कभी नहीं।';

  @override
  String get allowLocation => 'लोकेशन की अनुमति दें';

  @override
  String get noFriendsOnMap => 'अभी आपका कोई दोस्त अपना इलाका नहीं दिखा रहा।';

  @override
  String get hideMyArea => 'अपना इलाका इनसे छिपाएँ…';

  @override
  String get hiddenOnMap => 'इनसे छिपा है';

  @override
  String get companyOffers => 'ऑफ़र और टारगेट';

  @override
  String get offerIncentive => 'इंसेंटिव';

  @override
  String get offerTarget => 'टारगेट';

  @override
  String offerTill(String date) {
    return '$date तक';
  }

  @override
  String get imInButton => 'मैं शामिल हूँ';

  @override
  String get youAreInButton => 'आप शामिल हैं';

  @override
  String get requestsFromCompanies => 'कंपनियों की रिक्वेस्ट';

  @override
  String get companyRequestsEmpty => 'कंपनियों की कोई रिक्वेस्ट नहीं।';

  @override
  String get requestDeleted => 'रिक्वेस्ट हटा दी';

  @override
  String notifyContactRequest(String name) {
    return 'एक कंपनी से $name ने आपको ऑफ़र भेजा है। देखने के लिए टैप करें';
  }

  @override
  String get requestCancelled => 'रिक्वेस्ट रद्द हो गई';

  @override
  String get undo => 'वापस लें';

  @override
  String get myNetwork => 'मेरा नेटवर्क';

  @override
  String get peopleYouMayKnow => 'जिन्हें आप जानते होंगे';

  @override
  String get myFriends => 'दोस्त';

  @override
  String get noFriends =>
      'अभी कोई दोस्त नहीं है। जब आप और कोई एक-दूसरे को फ़ॉलो करें, तो वे यहाँ दिखेंगे।';

  @override
  String get noSuggestions => 'अभी कोई सुझाव नहीं है।';

  @override
  String get errorStrangerChatLimit =>
      'जो आपके दोस्त नहीं हैं, उनके साथ आप 5 चैट शुरू कर सकते हैं। एक-दूसरे को फ़ॉलो करने पर आप खुलकर चैट कर सकते हैं।';

  @override
  String get reportMessage => 'मैसेज की शिकायत करें';

  @override
  String get messageDelivered => 'पहुँच गया';

  @override
  String get messageRead => 'पढ़ लिया';

  @override
  String get newGroup => 'नया ग्रुप';

  @override
  String get groupName => 'ग्रुप का नाम';

  @override
  String get createGroup => 'ग्रुप बनाएँ';

  @override
  String get chooseMembers => 'लोग चुनें';

  @override
  String get groupMembers => 'सदस्य';

  @override
  String get groupAdmin => 'एडमिन';

  @override
  String get addPeople => 'लोग जोड़ें';

  @override
  String get removeFromGroup => 'हटाएँ';

  @override
  String get leaveGroup => 'ग्रुप छोड़ें';

  @override
  String get addButton => 'जोड़ें';

  @override
  String get notifications => 'सूचनाएँ';

  @override
  String get notificationsEmpty => 'अभी कोई सूचना नहीं है।';

  @override
  String get someone => 'किसी ने';

  @override
  String notifyPostLiked(String name) {
    return '$name ने आपकी पोस्ट लाइक की';
  }

  @override
  String notifyPostCommented(String name) {
    return '$name ने आपकी पोस्ट पर कमेंट किया';
  }

  @override
  String notifyCommentReplied(String name) {
    return '$name ने आपके कमेंट का जवाब दिया';
  }

  @override
  String notifyCommentLiked(String name) {
    return '$name ने आपका कमेंट लाइक किया';
  }

  @override
  String get notifyGeneral => 'आपके लिए कुछ नया है';

  @override
  String get notifyContentRemoved =>
      'आपकी शेयर की गई चीज़ ProCap के नियम तोड़ती थी, इसलिए हमने उसे हटा दिया';

  @override
  String get notifyModerationWarning =>
      'चेतावनी: आपकी शेयर की गई चीज़ ProCap के नियम तोड़ती है। तीन चेतावनी पर अकाउंट बंद हो जाता है';

  @override
  String get notifyVerificationApproved =>
      'आप RERA वेरिफ़ाइड हैं। अब आपका टिक हर जगह दिखेगा';

  @override
  String get notifyVerificationRejected =>
      'आपका RERA चेक मंज़ूर नहीं हुआ। वजह देखने और दोबारा भेजने के लिए टैप करें';

  @override
  String get notifySettingChatMessages => 'चैट मैसेज';

  @override
  String get notifySettingMessagePreview => 'मैसेज का टेक्स्ट दिखाएं';

  @override
  String get notifySettingMessagePreviewHint =>
      'बंद: लॉक स्क्रीन पर सिर्फ़ “नया मैसेज” दिखेगा';

  @override
  String get notifySettingLikes => 'मेरी पोस्ट पर लाइक';

  @override
  String get notifySettingComments => 'मेरी पोस्ट पर कमेंट';

  @override
  String get notifySettingReplies => 'मेरे कमेंट पर जवाब';

  @override
  String get notifySettingCommentLikes => 'मेरे कमेंट पर लाइक';

  @override
  String get sendPhoto => 'फ़ोटो';

  @override
  String get voiceButton => 'आवाज़';

  @override
  String get holdToRecord =>
      'बोलते समय आवाज़ वाला बटन दबाए रखें, फिर भेजने के लिए छोड़ दें।';

  @override
  String get releaseToSend => 'भेजने के लिए छोड़ें';

  @override
  String get microphoneNeeded =>
      'आवाज़ वाले मैसेज भेजने के लिए फ़ोन की सेटिंग में माइक की अनुमति दें।';

  @override
  String get chatPhoto => 'फ़ोटो';

  @override
  String get chatVoiceMessage => 'आवाज़ वाला मैसेज';

  @override
  String get play => 'चलाएँ';

  @override
  String get pause => 'रोकें';

  @override
  String get groups => 'ग्रुप';

  @override
  String get myGroups => 'मेरे ग्रुप';

  @override
  String get noGroupsYet =>
      'आप अभी किसी ग्रुप में नहीं हैं। नीचे किसी ग्रुप से जुड़ें या अपना ग्रुप बनाएँ।';

  @override
  String groupsInCity(String city) {
    return '$city के ग्रुप';
  }

  @override
  String memberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सदस्य',
      one: '1 सदस्य',
    );
    return '$_temp0';
  }

  @override
  String upvoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count अपवोट',
      one: '1 अपवोट',
    );
    return '$_temp0';
  }

  @override
  String replyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जवाब',
      one: '1 जवाब',
    );
    return '$_temp0';
  }

  @override
  String get newThread => 'नई चर्चा';

  @override
  String get addSubGroup => 'उप-ग्रुप जोड़ें';

  @override
  String get joinGroup => 'ग्रुप से जुड़ें';

  @override
  String get joinToRead => 'पढ़ने और चर्चा शुरू करने के लिए ग्रुप से जुड़ें।';

  @override
  String get noThreadsYet => 'अभी कोई चर्चा नहीं है। पहली चर्चा आप शुरू करें!';

  @override
  String get noRepliesYet => 'अभी कोई जवाब नहीं है।';

  @override
  String get replyPostedBelow => 'जवाब भेज दिया। देखने के लिए नीचे जाएँ।';

  @override
  String get writeReply => 'जवाब लिखें';

  @override
  String get groupDescription => 'ग्रुप के बारे में (ज़रूरी नहीं)';

  @override
  String get threadTitle => 'आपका सवाल या विषय';

  @override
  String get threadDetails => 'पूरी बात (ज़रूरी नहीं)';

  @override
  String get errorRemovedFromGroup => 'एडमिन ने आपको इस ग्रुप से हटा दिया है।';

  @override
  String get shareButton => 'शेयर करें';

  @override
  String get shareMyProfile => 'मेरी प्रोफ़ाइल शेयर करें';

  @override
  String get shareCardProfile => 'ProCap पर रियल एस्टेट प्रोफ़ेशनल';

  @override
  String get shareCardCertificate => 'इसमें सर्टिफ़िकेट मिला';

  @override
  String get shareCardBadge => 'यह बैज खुला';

  @override
  String get shareCardScore => 'नया स्कोर';

  @override
  String get shareCardFooter =>
      'मेरी प्रोफ़ाइल देखने के लिए स्कैन करें। अपनी प्रोफ़ाइल ProCap पर बनाएँ।';

  @override
  String get shareCardMessage => 'मेरी ProCap प्रोफ़ाइल देखें:';

  @override
  String get showOnWebTitle => 'मेरी प्रोफ़ाइल वेब पर दिखाएँ';

  @override
  String get showOnWebDetail =>
      'आपका लिंक जिसके पास है, वह आपका नाम, फ़ोटो, शहर, कंपनी, हुनर और वेरिफ़ाइड निशान देख सकता है। आपका फ़ोन नंबर कभी नहीं।';

  @override
  String get deleteAccount => 'मेरा अकाउंट डिलीट करें';

  @override
  String get deleteAccountWhat =>
      'आपकी प्रोफ़ाइल, पोस्ट, कमेंट, मैसेज और फ़ॉलोअर्स ProCap से तुरंत हट जाएँगे।';

  @override
  String get deleteAccountUndo =>
      'मन बदल गया? 30 दिन के अंदर फिर से साइन इन करें और सब वापस पाएँ। 30 दिन बाद सब हमेशा के लिए हट जाएगा।';

  @override
  String get accountDeletedTitle => 'आपने अपना अकाउंट डिलीट किया है';

  @override
  String accountDeletedDetail(String day) {
    return 'यह $day को हमेशा के लिए हट जाएगा। जहाँ छोड़ा था वहीं से शुरू करने के लिए इसे वापस लाएँ।';
  }

  @override
  String get restoreAccount => 'मेरा अकाउंट वापस लाएँ';

  @override
  String get downloadMyData => 'मेरा डेटा डाउनलोड करें';

  @override
  String get dataExportMessage => 'मेरा ProCap डेटा';

  @override
  String get tabFeed => 'फ़ीड';

  @override
  String get tabExplore => 'खोजें';

  @override
  String get tabTours => 'टूर';

  @override
  String get tabGames => 'गेम';

  @override
  String get leaderboard => 'लीडरबोर्ड';

  @override
  String get leaderboardPeopleYouFollow => 'जिन्हें आप फ़ॉलो करते हैं';

  @override
  String get leaderboardEmpty =>
      'एक लेवल खेलें और लोगों को फ़ॉलो करें, फिर अपनी रैंक देखें।';

  @override
  String leaderboardYourPlace(int rank, int stars) {
    return 'आप #$rank पर हैं, $stars स्टार के साथ';
  }

  @override
  String gameStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count स्टार',
      one: '1 स्टार',
    );
    return '$_temp0';
  }

  @override
  String get you => 'आप';

  @override
  String get gamesSubtitle => 'खेलें, सीखें और अपने नेटवर्क से मुकाबला करें।';

  @override
  String get featuredGame => 'खास';

  @override
  String get allGames => 'सभी गेम';

  @override
  String gameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गेम',
      one: '1 गेम',
    );
    return '$_temp0';
  }

  @override
  String get gameReadyToday => 'आज का लेवल तैयार है';

  @override
  String get playGame => 'खेलें';

  @override
  String get moreGamesSoon => 'और गेम जल्द आ रहे हैं';

  @override
  String get realtyRush => 'Realty Rush';

  @override
  String get towerSort => 'Tower Sort';

  @override
  String get smashCity => 'Smash City';

  @override
  String get realtyRushPitch =>
      'समय खत्म होने से पहले प्रॉपर्टी की फ़ोटो जोड़ें।';

  @override
  String gameStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन की स्ट्रीक',
      one: '1 दिन की स्ट्रीक',
    );
    return '$_temp0';
  }

  @override
  String get gamePlayedToday => 'आज खेल लिया। कल फिर आएँ';

  @override
  String get create => 'बनाएँ';

  @override
  String get messages => 'मैसेज';

  @override
  String get nightMode => 'रात का मोड';

  @override
  String get dayMode => 'दिन का मोड';

  @override
  String get lensMap => 'मैप';

  @override
  String get lensCommunities => 'कम्युनिटी';

  @override
  String get lensQa => 'सवाल-जवाब';

  @override
  String get bytes => 'बाइट्स';

  @override
  String get dropByte => 'बाइट डालें';

  @override
  String get dropByteHint => 'एक बार दिखेगी, फिर गायब';

  @override
  String get byteOpened => 'खोली गई';

  @override
  String get bytesEmpty =>
      'जिन्हें आप फ़ॉलो करते हैं, उनकी बाइट्स यहाँ दिखेंगी';

  @override
  String get byteGone => 'यह बाइट जा चुकी है। बाइट सिर्फ़ एक बार खुलती है।';

  @override
  String get byteDropped => 'बाइट डाल दी। 24 घंटे में गायब हो जाएगी।';

  @override
  String get gridEmpty =>
      'अभी कोई फ़ोटो नहीं। पहली फ़ोटो डालने के लिए + दबाएँ।';

  @override
  String get toursEmpty => 'अभी कोई प्रॉपर्टी टूर नहीं है।';

  @override
  String get tourVideoError => 'यह वीडियो नहीं चल पाया। इंटरनेट देखें।';

  @override
  String get tourPlay => 'वीडियो चलाएँ';

  @override
  String get tourPause => 'वीडियो रोकें';

  @override
  String get nearbyListings => 'लिस्टिंग';

  @override
  String get nearbyVisits => 'विज़िट';

  @override
  String get nearbyRentals => 'किराया';

  @override
  String get addLocation => 'लोकेशन जोड़ें';

  @override
  String get removeLocation => 'लोकेशन हटाएँ';

  @override
  String get placeAdded => 'लोकेशन जुड़ गई';

  @override
  String get placeHint =>
      'इलाके का नाम लिखें, या मैप खिसकाकर पिन सही जगह पर लाएँ। लोगों को जगह करीब 100 मीटर तक दिखेगी।';

  @override
  String get searchPlace => 'जगह खोजें';

  @override
  String get placeNotFound =>
      'इस नाम की जगह नहीं मिली। मैप को जगह पर लाएँ और नाम खुद लिखें।';

  @override
  String get placesCredit => 'जगहों के नाम OpenStreetMap से';

  @override
  String get placeName => 'इलाके का नाम (ज़रूरी नहीं)';

  @override
  String get placeNameExample => 'जैसे मालवीय नगर';

  @override
  String get goToMyArea => 'मेरे इलाके पर जाएँ';

  @override
  String get placeNeedsLocation =>
      'फ़ोन में लोकेशन की अनुमति दें, या मैप खुद खिसकाएँ।';

  @override
  String get placeKindQuestion => 'यह क्या है? (ज़रूरी नहीं)';

  @override
  String get placeKindListing => 'लिस्टिंग';

  @override
  String get placeKindVisit => 'साइट विज़िट';

  @override
  String get placeKindRental => 'किराये पर';

  @override
  String get useThisPlace => 'यह जगह चुनें';

  @override
  String get seePost => 'पोस्ट देखें';

  @override
  String get postTitle => 'पोस्ट';

  @override
  String get nearbyEmpty => 'आपके पास अभी कोई पोस्टिंग नहीं।';

  @override
  String get nearbyNeedsLocation =>
      'पास की पोस्टिंग देखने के लिए लोकेशन की अनुमति दें।';

  @override
  String get askQuestion => 'सवाल पूछें';

  @override
  String get ask => 'पूछें';

  @override
  String get sortTop => 'टॉप';

  @override
  String get sortNew => 'नए';

  @override
  String get sortUnsolved => 'बिना हल';

  @override
  String get all => 'सभी';

  @override
  String get topicReraLegal => 'RERA और कानून';

  @override
  String get topicHomeLoans => 'होम लोन';

  @override
  String get topicTaxesFees => 'टैक्स और फ़ीस';

  @override
  String get topicRentals => 'किराया';

  @override
  String get topicLand => 'ज़मीन';

  @override
  String get topicSociety => 'सोसाइटी';

  @override
  String get solved => 'हल हुआ';

  @override
  String get qaEmpty => 'अभी कोई सवाल नहीं। पहला सवाल पूछें!';

  @override
  String get questionTitleLabel => 'आपका सवाल';

  @override
  String get questionTitleError => 'कम से कम 10 अक्षर लिखें';

  @override
  String get questionDetailsLabel => 'ज़्यादा जानकारी (ज़रूरी नहीं)';

  @override
  String get topicLabel => 'विषय';

  @override
  String get question => 'सवाल';

  @override
  String get writeAnswer => 'जवाब लिखें';

  @override
  String get postAnswer => 'जवाब दें';

  @override
  String get markSolved => 'हल मानें';

  @override
  String get upvote => 'अपवोट';

  @override
  String get saved => 'सेव किए गए';

  @override
  String nearbyCount(int count, int km) {
    return '$km किमी में $count पोस्टिंग';
  }

  @override
  String distanceKm(String km) {
    return '$km किमी दूर';
  }

  @override
  String answerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जवाब',
      zero: 'कोई जवाब नहीं',
    );
    return '$_temp0';
  }

  @override
  String get headlineLabel => 'हेडलाइन (वैकल्पिक)';

  @override
  String get headlineHint => 'जैसे: रेज़िडेंशियल ब्रोकर · मालवीय नगर';

  @override
  String get bioLabel => 'अपने बारे में (वैकल्पिक)';

  @override
  String get savePost => 'सेव करें';

  @override
  String get unsavePost => 'सेव से हटाएँ';

  @override
  String get settingsAccount => 'अकाउंट';

  @override
  String get settingsPrivacy => 'प्राइवेसी';

  @override
  String get profilePosts => 'पोस्ट';

  @override
  String get profileThoughts => 'विचार';

  @override
  String get profileAchievements => 'उपलब्धियाँ';

  @override
  String get profilePostsEmpty =>
      'आपकी फ़ोटो वाली पोस्ट यहाँ दिखेंगी। पोस्ट करने के लिए ऊपर बनाएँ दबाएँ।';

  @override
  String get profileThoughtsEmpty => 'बिना फ़ोटो वाली आपकी पोस्ट यहाँ दिखेंगी।';

  @override
  String get personPostsEmpty => 'अभी कोई फ़ोटो पोस्ट नहीं।';

  @override
  String get personThoughtsEmpty => 'अभी कोई विचार नहीं।';

  @override
  String get savedEmpty =>
      'अभी कुछ सेव नहीं है। पोस्ट पर बुकमार्क दबाएँ, वह यहाँ आ जाएगी।';

  @override
  String get chatToday => 'आज';

  @override
  String get chatYesterday => 'कल';

  @override
  String unreadChats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चैट नहीं पढ़ीं',
      one: '1 चैट नहीं पढ़ी',
    );
    return '$_temp0';
  }

  @override
  String get allCaughtUp => 'सब पढ़ लिया';

  @override
  String get searchChats => 'लोग और चैट खोजें';

  @override
  String get unread => 'नहीं पढ़े';

  @override
  String get noMatchingChats => 'कोई चैट नहीं मिली।';

  @override
  String get yourBytes => 'आपकी बाइट';

  @override
  String yourBytesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आपकी बाइट, $count चालू',
      one: 'आपकी बाइट, 1 चालू',
    );
    return '$_temp0';
  }

  @override
  String byteHoursLeft(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours घंटे बचे',
      one: '1 घंटा बचा',
      zero: '1 घंटे से कम बचा',
    );
    return '$_temp0';
  }

  @override
  String get myBytesEmpty =>
      'आपने अभी तक कोई बाइट नहीं डाली। दूसरे हर बाइट 24 घंटे देखते हैं; आपके लिए यह यहाँ रहती है।';

  @override
  String get bytesLiveNow => 'अभी चालू';

  @override
  String get bytesEarlier => 'पहले की';

  @override
  String get bytesEarlierNote => 'इन्हें सिर्फ़ आप देख सकते हैं।';

  @override
  String bytesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बाइट डाली गईं। 24 घंटे में हट जाएँगी।',
      one: '1 बाइट डाली गई। 24 घंटे में हट जाएगी।',
    );
    return '$_temp0';
  }

  @override
  String get search => 'खोज';

  @override
  String bytesNew(int count) {
    return '$count नई';
  }

  @override
  String yearsShort(int years) {
    return '$years साल';
  }

  @override
  String get experienceFigure => 'अनुभव';

  @override
  String get answersLabel => 'जवाब';

  @override
  String get noMatchingPeople => 'कोई नहीं मिला।';

  @override
  String get chatSharedPost => 'पोस्ट शेयर की';

  @override
  String get sharedPostUnavailable => 'यह पोस्ट उपलब्ध नहीं है';

  @override
  String get shareNoteHint => 'संदेश लिखें…';

  @override
  String sharedPostBy(String name) {
    return '$name की पोस्ट';
  }

  @override
  String get sendTo => 'किसे भेजें';

  @override
  String get shareToOtherApps => 'दूसरे ऐप में शेयर करें';

  @override
  String get shareNoPeople =>
      'पोस्ट भेजने के लिए लोगों से चैट करें या उन्हें फ़ॉलो करें।';

  @override
  String get followersLabel => 'फ़ॉलोअर्स';

  @override
  String get noFollowers => 'अभी कोई फ़ॉलोअर नहीं।';

  @override
  String get noFollowing => 'अभी किसी को फ़ॉलो नहीं किया।';

  @override
  String get exploreSubtitle => 'ProCap पर सबकी फ़ोटो।';

  @override
  String get communitiesSubtitle =>
      'आपके इलाके, आपके काम और आपके सवालों के ग्रुप।';

  @override
  String get createCommunity => 'कम्युनिटी बनाएँ';

  @override
  String get createCommunitySubtitle =>
      'किसी इलाके, विषय या अपने काम पर लोगों को साथ लाएँ।';

  @override
  String get searchCommunities => 'कम्युनिटी खोजें';

  @override
  String get searchEverythingHint => 'लोग, कंपनियाँ, पोस्ट खोजें…';

  @override
  String get clearSearch => 'मिटाएँ';

  @override
  String get searchIntro =>
      'लोग, कंपनियाँ, कम्युनिटी, हैशटैग, सवाल और पोस्ट खोजें।';

  @override
  String get searchTypeMore => 'कम से कम 3 अक्षर लिखें।';

  @override
  String searchNothingFound(String query) {
    return '“$query” के लिए कुछ नहीं मिला।';
  }

  @override
  String get searchPeople => 'लोग';

  @override
  String get searchCompanies => 'कंपनियाँ';

  @override
  String get searchHashtags => 'हैशटैग';

  @override
  String get searchQuestions => 'सवाल';

  @override
  String get searchPosts => 'पोस्ट';

  @override
  String get yourCommunities => 'आपकी कम्युनिटी';

  @override
  String communitiesJoined(int count) {
    return '$count में जुड़े';
  }

  @override
  String get joinCommunityHint => 'किसी कम्युनिटी से जुड़ें, वह यहाँ दिखेगी।';

  @override
  String get noCommunitiesMatch => 'कोई कम्युनिटी नहीं मिली।';

  @override
  String communitiesInCity(String city) {
    return '$city की कम्युनिटी';
  }

  @override
  String get joinCommunity => 'जुड़ें';

  @override
  String get joinedCommunity => 'जुड़े हैं';

  @override
  String leftCommunity(String name) {
    return 'आपने $name छोड़ दी';
  }

  @override
  String get startDiscussion => 'चर्चा शुरू करें';

  @override
  String get discussions => 'चर्चाएँ';

  @override
  String get discussionsOrder => 'सबसे ज़्यादा पसंद वाली पहले';

  @override
  String get noDiscussionsYet => 'अभी कोई चर्चा नहीं। पहली आप शुरू करें।';

  @override
  String get joinToReadCommunity => 'चर्चाएँ पढ़ने और शुरू करने के लिए जुड़ें।';

  @override
  String get communityPreview => 'झलक';

  @override
  String get communityName => 'नाम';

  @override
  String get communityNameHint => 'जैसे, वैशाली नगर रीसेल';

  @override
  String get communityNamePlaceholder => 'आपकी कम्युनिटी का नाम';

  @override
  String get communityDescription => 'विवरण';

  @override
  String get communityDescriptionHint =>
      'यह कम्युनिटी किस लिए है, और किसे जुड़ना चाहिए?';

  @override
  String get createCommunityButton => 'कम्युनिटी बनाएँ';

  @override
  String openCommunity(String name) {
    return '$name खोलें';
  }

  @override
  String get editPost => 'पोस्ट बदलें';

  @override
  String get archivePost => 'आर्काइव करें';

  @override
  String get deletePost => 'डिलीट करें';

  @override
  String get postArchived =>
      'पोस्ट आर्काइव हो गई। इसे सिर्फ़ आप सेटिंग्स → आर्काइव में देख सकते हैं।';

  @override
  String get postDeleted => 'पोस्ट डिलीट हो गई';

  @override
  String get showOnProfile => 'प्रोफ़ाइल पर दिखाएँ';

  @override
  String get postBackOnProfile => 'पोस्ट फिर से आपकी प्रोफ़ाइल पर है';

  @override
  String get archive => 'आर्काइव';

  @override
  String get archiveEmpty =>
      'आप जो पोस्ट आर्काइव करेंगे, वे यहाँ दिखेंगी। इन्हें सिर्फ़ आप देख सकते हैं।';

  @override
  String get editedLabel => 'बदला गया';

  @override
  String get postCannotBeEdited => 'यह पोस्ट अब बदली नहीं जा सकती।';

  @override
  String get levelsTitle => 'लेवल';

  @override
  String levelName(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      '1': 'नया साथी',
      '2': 'ब्रॉन्ज़',
      '3': 'सिल्वर',
      '4': 'गोल्ड',
      '5': 'प्लैटिनम',
      '6': 'डायमंड',
      'other': 'लेवल $level',
    });
    return '$_temp0';
  }

  @override
  String levelNumber(int level) {
    return 'लेवल $level';
  }

  @override
  String pointsCount(int count) {
    return '$count पॉइंट';
  }

  @override
  String pointsToNext(int count, String name) {
    return '$name तक $count पॉइंट';
  }

  @override
  String get topLevelReached => 'आप सबसे ऊँचे लेवल पर हैं';

  @override
  String streakDays(int count) {
    return '$count दिन लगातार';
  }

  @override
  String streakBonusIn(int count) {
    return '+50 बोनस में $count दिन बाकी';
  }

  @override
  String get streakBonusEarned => 'आज +50 हफ़्ते का बोनस मिला';

  @override
  String longestStreak(int count) {
    return 'सबसे लंबी: $count दिन';
  }

  @override
  String get noStreak => 'लगातार गिनती शुरू करने के लिए आज पोस्ट करें या खेलें';

  @override
  String get allLevels => 'सभी लेवल';

  @override
  String levelStartsAt(int count) {
    return '$count पॉइंट से';
  }

  @override
  String get yourLevelNow => 'आप यहाँ हैं';

  @override
  String get howToEarn => 'पॉइंट कैसे कमाएँ';

  @override
  String get earnByPosting => 'पोस्ट करें: +5, दिन में 3 तक';

  @override
  String get earnByLikes => '5 लोगों को पसंद आई पोस्ट: +2';

  @override
  String get earnByGames => 'गेम का लेवल पूरा करें: +10';

  @override
  String get earnByStreak =>
      'हर दिन पोस्ट करें या खेलें: +5, और हर 7वें दिन +50';

  @override
  String get pointsHistory => 'आपके पॉइंट';

  @override
  String get seeAllPoints => 'सारे पॉइंट देखें';

  @override
  String get noPointsYet =>
      'अभी कोई पॉइंट नहीं। पहले पॉइंट के लिए पोस्ट करें या गेम खेलें।';

  @override
  String pointSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'post': 'पोस्ट की',
      'postRemoved': 'पोस्ट हटाई गई',
      'postLiked': 'पोस्ट 5 लोगों को पसंद आई',
      'gameLevel': 'गेम का लेवल पूरा',
      'streakDay': 'रोज़ की गिनती',
      'streakWeek': '7 दिन का बोनस',
      'teamMember': 'बुलाया दोस्त सक्रिय रहा',
      'other': 'पॉइंट',
    });
    return '$_temp0';
  }

  @override
  String get badgesTitle => 'बैज';

  @override
  String badgeName(String badge) {
    String _temp0 = intl.Intl.selectLogic(badge, {
      'foundingMember': 'संस्थापक सदस्य',
      'firstPost': 'पहली पोस्ट',
      'likedPost': 'सबकी पसंद',
      'streak7': 'एक हफ़्ता लगातार',
      'streak30': 'एक महीना लगातार',
      'games10': 'गेम खिलाड़ी',
      'other': 'बैज',
    });
    return '$_temp0';
  }

  @override
  String badgeHowTo(String badge) {
    String _temp0 = intl.Intl.selectLogic(badge, {
      'foundingMember': 'ProCap के पहले 1,000 लोगों में से एक',
      'firstPost': 'अपनी पहली पोस्ट शेयर करें',
      'likedPost': 'किसी पोस्ट को 5 लोगों की पसंद मिले',
      'streak7': '7 दिन लगातार पोस्ट करें या खेलें',
      'streak30': '30 दिन लगातार पोस्ट करें या खेलें',
      'games10': 'गेम के 10 लेवल पूरे करें',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String foundingMemberNumber(int number) {
    return 'नंबर $number';
  }

  @override
  String get badgeLocked => 'अभी नहीं मिला';

  @override
  String levelUpHeadline(String name) {
    return 'आप $name पर पहुँच गए!';
  }

  @override
  String get newBadgeHeadline => 'नया बैज!';

  @override
  String get celebrationDone => 'ठीक है';

  @override
  String get levelReached => 'पूरा हुआ';

  @override
  String levelUnlocks(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      '1': 'ProCap में सब कुछ खुला है',
      '2': 'आपकी फ़ोटो पर ब्रॉन्ज़ घेरा',
      '3': 'आपकी फ़ोटो पर सिल्वर घेरा',
      '4': 'आपकी फ़ोटो पर गोल्ड घेरा',
      '5': 'आप अपने कोर्स बेच सकते हैं',
      '6': 'डायमंड घेरा और शहर की लीडरबोर्ड पर स्टार',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get earnByTeam => 'आपका बुलाया दोस्त एक हफ़्ते बाद भी सक्रिय रहे: +50';

  @override
  String get cityLeaderboard => 'शहर की लीडरबोर्ड';

  @override
  String get leaderboardThisWeek => 'इस हफ़्ते';

  @override
  String get leaderboardAllTime => 'अब तक';

  @override
  String get cityLeaderboardEmpty =>
      'आपके शहर में अभी किसी के पॉइंट नहीं हैं। पहले बनें।';

  @override
  String get leaderboardNotListed =>
      'आप अभी टॉप 50 में नहीं हैं। पोस्ट करते और खेलते रहें।';

  @override
  String get leaderboardUpdated => 'हर घंटे अपडेट होती है';

  @override
  String get youLabel => 'आप';

  @override
  String leaderboardPlace(int place) {
    return '$placeवाँ स्थान';
  }

  @override
  String get privateAccount => 'प्राइवेट अकाउंट';

  @override
  String get privateAccountHint =>
      'आपकी पोस्ट, पोर्टफोलियो और टूर सिर्फ़ आपके फ़ॉलोअर्स देखेंगे।';

  @override
  String get privateProfileLocked =>
      'यह अकाउंट प्राइवेट है। इनकी पोस्ट देखने के लिए फ़ॉलो करें।';

  @override
  String get followRequests => 'फ़ॉलो रिक्वेस्ट';

  @override
  String get followRequestsEmpty => 'कोई फ़ॉलो रिक्वेस्ट नहीं';

  @override
  String notifyNewFollower(String name) {
    return '$name ने आपको फ़ॉलो किया';
  }

  @override
  String notifyFollowRequested(String name) {
    return '$name आपको फ़ॉलो करना चाहते हैं';
  }

  @override
  String notifyFollowAccepted(String name) {
    return '$name ने आपकी फ़ॉलो रिक्वेस्ट मंज़ूर की';
  }

  @override
  String get notifySettingNewFollowers => 'नए फ़ॉलोअर्स';

  @override
  String get notifySettingFollowAccepted => 'फ़ॉलो रिक्वेस्ट मंज़ूर';

  @override
  String get profileTeam => 'टीम';

  @override
  String get teamYou => 'आप';

  @override
  String get teamYourLeader => 'आपके लीडर';

  @override
  String get teamLeave => 'टीम छोड़ें';

  @override
  String get teamLeft => 'आपने टीम छोड़ दी';

  @override
  String get teamRemove => 'टीम से हटाएँ';

  @override
  String get teamRemoved => 'आपकी टीम से हटाया';

  @override
  String get teamEmpty =>
      'अभी कोई टीम नहीं। किसी की प्रोफ़ाइल खोलें और टीम में जोड़ें दबाएँ।';

  @override
  String get teamWhoSees => 'मेरी टीम कौन देखे';

  @override
  String get teamOnlyMe => 'सिर्फ़ मैं';

  @override
  String get teamFollowers => 'फ़ॉलोअर्स';

  @override
  String get teamEveryone => 'सभी';

  @override
  String get teamInvitesHeading => 'टीम के न्योते';

  @override
  String teamInviteFrom(String name) {
    return '$name आपको अपनी टीम में चाहते हैं';
  }

  @override
  String get teamInviteDeclined => 'न्योता मना किया';

  @override
  String get teamAdd => 'टीम में जोड़ें';

  @override
  String get teamInviteSent => 'न्योता भेजा';

  @override
  String get teamInviteTakenBack => 'न्योता वापस लिया';

  @override
  String get teamJoin => 'उनकी टीम में जुड़ें';

  @override
  String get teamInYourTeam => 'आपकी टीम में';

  @override
  String get errorTeamLoop => 'आप उस टीम में नहीं जुड़ सकते जो आपके नीचे है।';

  @override
  String notifyTeamInvite(String name) {
    return '$name आपको अपनी टीम में जोड़ना चाहते हैं';
  }

  @override
  String notifyTeamJoined(String name) {
    return '$name आपकी टीम में जुड़े';
  }

  @override
  String get notifySettingTeamInvites => 'टीम के न्योते';

  @override
  String get notifySettingTeamJoined => 'टीम में नए लोग';

  @override
  String get teamMyTeam => 'मेरी टीम';

  @override
  String get teamOnlyMeHint => 'सिर्फ़ आप अपनी टीम देखें';

  @override
  String get teamFollowersHint => 'जो लोग आपको फ़ॉलो करते हैं';

  @override
  String get teamEveryoneHint => 'ProCap पर कोई भी';

  @override
  String get teamShow => 'टीम देखें';

  @override
  String get teamHide => 'टीम छिपाएँ';

  @override
  String get sponsoredLabel => 'प्रायोजित';

  @override
  String get boostInterested => 'मुझे रुचि है';

  @override
  String get boostInterestSent => 'रुचि भेजी गई';

  @override
  String boostInterestSentTo(String company) {
    return '$company को भेजा गया। वे आपसे संपर्क कर सकते हैं।';
  }

  @override
  String get boostPost => 'पोस्ट बूस्ट करें';

  @override
  String get boostWhoSees => 'कौन देखेगा';

  @override
  String get boostAllCities => 'सभी शहर';

  @override
  String get boostHowLong => 'कितने दिन';

  @override
  String boostDays(int days) {
    return '$days दिन';
  }

  @override
  String get boostBudget => 'बजट';

  @override
  String get boostReviewNote =>
      'हर बूस्ट चलने से पहले BrickBytes जाँचता है। अभी कोई भुगतान नहीं।';

  @override
  String get boostAlreadyRunning =>
      'इस पोस्ट का एक बूस्ट पहले से जाँच में है या चल रहा है। उसे मेरे बूस्ट में देखें।';

  @override
  String get boostSend => 'जाँच के लिए भेजें';

  @override
  String get boostSent => 'जाँच के लिए भेजा गया';

  @override
  String get myBoosts => 'मेरे बूस्ट';

  @override
  String get myBoostsEmpty =>
      'अभी कोई बूस्ट नहीं। अपनी पोस्ट पर ••• दबाएँ, फिर पोस्ट बूस्ट करें।';

  @override
  String get boostStatusPending => 'जाँच बाकी';

  @override
  String get boostStatusRunning => 'चल रहा है';

  @override
  String get boostStatusRejected => 'मंज़ूर नहीं';

  @override
  String get boostStatusStopped => 'रोका गया';

  @override
  String get boostStatusFinished => 'पूरा हुआ';

  @override
  String get boostViews => 'व्यू';

  @override
  String get boostReach => 'लोग';

  @override
  String get boostClicks => 'टैप';

  @override
  String boostSpentOf(String spent, String budget) {
    return '$budget में से $spent खर्च';
  }

  @override
  String get boostStop => 'रोकें';

  @override
  String get boostStopped => 'बूस्ट रोका गया';

  @override
  String get boostWhoSeesHint => 'चुनें कि आपकी पोस्ट कौन देखेगा।';

  @override
  String get boostMyCityHint => 'आपके शहर के लोग';

  @override
  String get boostAllCitiesHint => 'ProCap पर सभी';

  @override
  String get boostHowLongHint =>
      'हर दिन थोड़ा-थोड़ा दिखेगी। पैसे वही, दिन ज़्यादा।';

  @override
  String boostPerDayShort(String perDay) {
    return 'रोज़ $perDay';
  }

  @override
  String get boostBudgetHint => 'ज़्यादा पैसे, ज़्यादा लोग देखेंगे।';

  @override
  String boostTimes(String views) {
    return '$views बार';
  }

  @override
  String get boostYourPost => 'आपकी पोस्ट';

  @override
  String get boostShownAbout => 'लगभग';

  @override
  String get boostHeroCaption => 'बार लोगों की फ़ीड में दिखेगी';

  @override
  String boostPerDay(String perDay, int days) {
    return '$days दिन तक रोज़ लगभग $perDay';
  }

  @override
  String get consentVisitNamesTitle => 'प्रोफ़ाइल देखने पर मेरा नाम दिखाएँ';

  @override
  String get consentVisitNamesDetail =>
      'लोग देखेंगे कि आपने उनकी प्रोफ़ाइल देखी, और आप देखेंगे कि आपकी प्रोफ़ाइल किसने देखी। बंद: आप बिना नाम के देखते हैं और सिर्फ़ गिनती दिखती है।';

  @override
  String get insights => 'इनसाइट्स';

  @override
  String insightsDays(int days) {
    return '$days दिन';
  }

  @override
  String get insightsProfileVisits => 'प्रोफ़ाइल विज़िट';

  @override
  String get insightsReached => 'कितने लोगों तक पहुँचे';

  @override
  String get insightsEngagement => 'लाइक, कमेंट, शेयर';

  @override
  String get insightsFollowers => 'नए फ़ॉलोअर';

  @override
  String insightsPercentVs(int percent, int days) {
    return '$percent% पिछले $days दिनों से';
  }

  @override
  String insightsSame(int days) {
    return 'पिछले $days दिनों जितना';
  }

  @override
  String get insightsSameShort => 'कोई बदलाव नहीं';

  @override
  String insightsUpFrom(int before) {
    return 'पहले $before था, अब ज़्यादा';
  }

  @override
  String insightsDownFrom(int before) {
    return 'पहले $before था, अब कम';
  }

  @override
  String get insightsMore => 'ज़्यादा';

  @override
  String get insightsFewer => 'कम';

  @override
  String insightsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get insightsReactions => 'लोगों ने क्या किया';

  @override
  String get insightsReactionsEmpty =>
      'इस समय में कोई लाइक, कमेंट या शेयर नहीं।';

  @override
  String get insightsReactionsPerDay => 'हर दिन लाइक, कमेंट, शेयर';

  @override
  String get insightsInTotal => 'कुल';

  @override
  String insightsPerHundred(int count) {
    return 'देखने वाले हर 100 लोगों पर $count लाइक, कमेंट, शेयर या सेव';
  }

  @override
  String insightsSeenBy(int people) {
    final intl.NumberFormat peopleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String peopleString = peopleNumberFormat.format(people);

    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$peopleString लोगों ने देखा',
      one: '1 व्यक्ति ने देखा',
    );
    return '$_temp0';
  }

  @override
  String get insightsFollowerGrowth => 'नए फ़ॉलोअर, जुड़ते हुए';

  @override
  String get insightsWeekdays => 'हफ़्ते के दिन के हिसाब से व्यू';

  @override
  String insightsBestWeekday(String day) {
    return 'आपकी पोस्ट सबसे ज़्यादा $day को देखी जाती हैं';
  }

  @override
  String insightsSoFar(String count) {
    return 'अब तक $count';
  }

  @override
  String get insightsReachSoon => 'एक घंटे में तैयार';

  @override
  String get insightsPerDay => 'रोज़ का';

  @override
  String insightsBestDay(String count) {
    return 'सबसे अच्छा दिन: $count';
  }

  @override
  String get insightsViewsPerDay => 'रोज़ पोस्ट व्यू';

  @override
  String get insightsTopPosts => 'आपकी सबसे अच्छी पोस्ट';

  @override
  String get insightsTopPostsEmpty =>
      'इस समय में कोई पोस्ट नहीं। कुछ पोस्ट करें और देखें कैसा चलता है।';

  @override
  String insightsTopPostLine(int reached, int likes, int comments, int shares) {
    return '$reached तक पहुँची · $likes लाइक · $comments कमेंट · $shares शेयर';
  }

  @override
  String get insightsPhotoPost => 'फ़ोटो पोस्ट';

  @override
  String get insightsAudience => 'आपकी पोस्ट कौन देखता है';

  @override
  String get insightsAudienceEmpty =>
      'जब एक शहर या लेवल के 5 या ज़्यादा लोग आपकी पोस्ट देखेंगे, तब दिखेगा।';

  @override
  String get insightsCities => 'शहर';

  @override
  String get insightsLevels => 'लेवल';

  @override
  String insightsPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लोग',
      one: '1 व्यक्ति',
    );
    return '$_temp0';
  }

  @override
  String get insightsVisitors => 'प्रोफ़ाइल देखने वाले';

  @override
  String get insightsVisitorsEmpty => 'इस समय में किसी ने नहीं देखा।';

  @override
  String insightsPrivateVisitors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count और लोगों ने बिना नाम दिखाए देखा',
      one: '1 और व्यक्ति ने बिना नाम दिखाए देखा',
    );
    return '$_temp0';
  }

  @override
  String insightsVisitorsHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count लोगों ने आपकी प्रोफ़ाइल देखी। कौन, यह देखने के लिए देखते समय अपना नाम दिखाएँ।',
      one: '1 व्यक्ति ने आपकी प्रोफ़ाइल देखी। कौन, यह देखने के लिए देखते समय अपना नाम दिखाएँ।',
    );
    return '$_temp0';
  }

  @override
  String get insightsShowMyName => 'मेरा नाम दिखाएँ';

  @override
  String get postInsights => 'पोस्ट इनसाइट्स';

  @override
  String get insightsViews => 'व्यू';

  @override
  String get insightsLikes => 'लाइक';

  @override
  String get insightsComments => 'कमेंट';

  @override
  String get insightsShares => 'शेयर';

  @override
  String get insightsSaves => 'सेव';

  @override
  String insightsFromBoost(int views, int people) {
    return 'आपके बूस्ट से: $views व्यू, $people लोग';
  }

  @override
  String get recordVideo => 'वीडियो रिकॉर्ड करें';

  @override
  String get chooseVideo => 'गैलरी से वीडियो';

  @override
  String get videoTooLong =>
      'यह वीडियो 60 सेकंड से लंबा है। छोटा वीडियो चुनें।';

  @override
  String get videoTooBig => 'यह वीडियो बहुत बड़ा है। छोटा वीडियो रिकॉर्ड करें।';

  @override
  String get addTour => 'टूर जोड़ें';

  @override
  String get newTourTitle => 'नया टूर';

  @override
  String get videoTour => 'वीडियो टूर';

  @override
  String get tourPreparing => 'आपका वीडियो तैयार हो रहा है…';

  @override
  String get tourPlaceLabel => 'जगह';

  @override
  String get tourPlaceHint => 'जैसे, वैशाली नगर';

  @override
  String get tourCaptionLabel => 'इस प्रॉपर्टी के बारे में';

  @override
  String get postTour => 'टूर पोस्ट करें';

  @override
  String get postingTour => 'पोस्ट हो रहा है…';

  @override
  String get tourPosted => 'टूर पोस्ट हो गया';

  @override
  String get chooseAnotherVideo => 'दूसरा वीडियो चुनें';

  @override
  String videoLength(int seconds) {
    return '$seconds सेकंड';
  }

  @override
  String get postingStory => 'आपकी स्टोरी में जुड़ रहा है…';

  @override
  String get photoPost => 'फ़ोटो पोस्ट';

  @override
  String get photoPostHint => 'आपकी गैलरी से';

  @override
  String get camera => 'कैमरा';

  @override
  String get cameraHint => 'अभी फ़ोटो खींचें';

  @override
  String get videoTourHint => 'प्रॉपर्टी दिखाएं, 60 सेकंड';

  @override
  String get writePostHint => 'कोई खबर या सलाह बताएं';

  @override
  String get dropByteCreateHint => 'एक बार खुलने वाली फ़ोटो, 24 घंटे में गायब';

  @override
  String followRequestsFrom(String name, String others) {
    return '$name और $others अन्य';
  }

  @override
  String get addVideoTitle => 'वीडियो जोड़ें';

  @override
  String get addPhotoTitle => 'फ़ोटो जोड़ें';

  @override
  String get recordVideoHint => '60 सेकंड तक';

  @override
  String get chooseVideoHint => 'फ़ोन में रखा वीडियो';

  @override
  String get takePhotoHint => 'अभी कैमरा इस्तेमाल करें';

  @override
  String get byteShapeHint => 'अपने बाइट के लिए फ़्रेम चुनें';

  @override
  String get byteShapeBlob => 'बुलबुला';

  @override
  String get byteShapeStar => 'तारा';

  @override
  String get byteShapeArch => 'मेहराब';

  @override
  String get byteShapeTicket => 'टिकट';

  @override
  String get byteShapeBurst => 'धमाका';

  @override
  String get businessAccount => 'बिज़नेस अकाउंट';

  @override
  String get businessIntro =>
      'डेवलपर कंपनियों के लिए। अपनी कंपनी की जानकारी एक बार भेजें। जाँच के बाद आप कंपनी डैशबोर्ड से एसोसिएट्स जोड़ सकेंगे और विज्ञापन चला सकेंगे।';

  @override
  String get businessNone => 'अपनी कंपनी रजिस्टर करें';

  @override
  String get businessPending =>
      'हम आपकी जानकारी जाँच रहे हैं। हम आपको ईमेल करेंगे और यहाँ भी बताएँगे।';

  @override
  String get businessApproved =>
      'आपकी कंपनी वेरिफ़ाइड है। कंप्यूटर पर कंपनी डैशबोर्ड खोलें:';

  @override
  String get companyLegalName => 'कंपनी का रजिस्टर्ड नाम';

  @override
  String get companyLegalNameHint => 'जैसा GST रजिस्ट्रेशन पर है';

  @override
  String get businessCity => 'शहर';

  @override
  String get gstNumberLabel => 'GST नंबर';

  @override
  String get gstNumberHint => '15 अक्षर और अंक, जैसे 08ABCDE1234F1Z5';

  @override
  String get reraDocumentPhoto => 'RERA रजिस्ट्रेशन की फ़ोटो';

  @override
  String get registeredAddressLabel => 'रजिस्टर्ड ऑफ़िस का पता';

  @override
  String get registeredAddressHint => 'जैसा GST रजिस्ट्रेशन पर है';

  @override
  String get operatingAddressLabel => 'जहाँ से काम करते हैं (ज़रूरी नहीं)';

  @override
  String get operatingAddressHint => 'सिर्फ़ अगर अलग हो';

  @override
  String get ownerNameLabel => 'मालिक का नाम';

  @override
  String get ownerMobileLabel => 'मालिक का मोबाइल नंबर';

  @override
  String get ownerEmailLabel => 'ईमेल';

  @override
  String get ownerEmailHint => 'वेरिफ़ाई होने पर हम आपको ईमेल करेंगे';

  @override
  String get businessSent => 'भेज दिया। हम जाँच करके आपको ईमेल करेंगे।';

  @override
  String get copyLink => 'लिंक कॉपी करें';

  @override
  String get linkCopied => 'लिंक कॉपी हो गया';

  @override
  String get errorFillThisIn => 'यह भरें';

  @override
  String get errorGstFormat => 'GST नंबर जाँचें: 15 अक्षर और अंक';

  @override
  String get errorMobileFormat => '10 अंकों का मोबाइल नंबर लिखें';

  @override
  String get errorEmailFormat => 'ईमेल पता जाँचें';

  @override
  String get errorAddressShort => 'पूरा पता लिखें';

  @override
  String get errorReraPhotoNeeded => 'RERA रजिस्ट्रेशन की फ़ोटो जोड़ें';

  @override
  String get errorGstTaken =>
      'इस GST नंबर का ProCap बिज़नेस अकाउंट पहले से है।';

  @override
  String get errorAlreadyWaiting => 'आपकी जानकारी की जाँच पहले से चल रही है।';

  @override
  String get errorTooManyToday => 'आज बहुत बार कोशिश हो गई। कल फिर कोशिश करें।';

  @override
  String get notifyBusinessApproved =>
      'आपकी कंपनी वेरिफ़ाइड है। शुरू करने के लिए कंपनी डैशबोर्ड खोलें।';

  @override
  String get notifyBusinessRejected =>
      'आपकी बिज़नेस जानकारी मंज़ूर नहीं हुई। वजह देखने के लिए टैप करें।';

  @override
  String get continueWithGoogle => 'Google से जारी रखें';

  @override
  String get orLabel => 'या';

  @override
  String get errorGoogleTaken =>
      'यह Google अकाउंट किसी दूसरे ProCap अकाउंट से जुड़ा है। इसे सेटिंग्स, फिर ईमेल में कोड से जोड़ें।';

  @override
  String get connectGoogle => 'Google जोड़ें';

  @override
  String get connectGoogleHint => 'अगली बार Google से साइन इन करें';

  @override
  String get googleConnected => 'Google जुड़ा है';

  @override
  String get loginWithPasswordTitle => 'ProCap में लॉग इन करें';

  @override
  String get loginIdentifierLabel => 'यूज़रनेम, फ़ोन या ईमेल';

  @override
  String get passwordLabel => 'पासवर्ड';

  @override
  String get newPasswordLabel => 'नया पासवर्ड';

  @override
  String get passwordHint => 'कम से कम 8 अक्षर';

  @override
  String get showPassword => 'पासवर्ड दिखाएँ';

  @override
  String get hidePassword => 'पासवर्ड छिपाएँ';

  @override
  String get logIn => 'लॉग इन करें';

  @override
  String get loginWithCode => 'कोड से लॉग इन करें';

  @override
  String get createNewAccount => 'नया अकाउंट बनाएँ';

  @override
  String get haveAccount => 'पहले से अकाउंट है? लॉग इन करें';

  @override
  String get signupTitle => 'अपना अकाउंट बनाएँ';

  @override
  String get signupSubtitle =>
      'आपकी पहचान जाँचने के लिए हम 6 अंकों का कोड भेजेंगे।';

  @override
  String get signupWithPhone => 'फ़ोन';

  @override
  String get signupWithEmail => 'ईमेल';

  @override
  String get emailLabel => 'ईमेल';

  @override
  String emailCodeSentTo(String email) {
    return '$email पर भेजा गया 6 अंकों का कोड डालें';
  }

  @override
  String get changeEmail => 'ईमेल बदलें';

  @override
  String get newAccountTitle => 'यूज़रनेम और पासवर्ड चुनें';

  @override
  String get newAccountSubtitle => 'इनसे आप लॉग इन करेंगे।';

  @override
  String get loginDetailsTitle => 'अपना यूज़रनेम और पासवर्ड सेट करें';

  @override
  String get loginDetailsSubtitle => 'अगली बार कोड के बजाय इनसे लॉग इन करें।';

  @override
  String get usernameLabel => 'यूज़रनेम';

  @override
  String get usernameHint => '3–30 छोटे अक्षर, अंक, . या _';

  @override
  String get usernameFree => 'उपलब्ध है';

  @override
  String get createAccountButton => 'अकाउंट बनाएँ';

  @override
  String get usernameSaved => 'यूज़रनेम सेव हो गया';

  @override
  String get passwordSaved => 'पासवर्ड बदल गया';

  @override
  String get errorWrongLogin =>
      'यूज़रनेम या पासवर्ड गलत है। जाँचकर फिर कोशिश करें।';

  @override
  String get errorUsernameTaken =>
      'यह यूज़रनेम पहले से लिया हुआ है। कोई दूसरा चुनें।';

  @override
  String get errorUsernameInvalid =>
      '3–30 छोटे अक्षर, अंक, . या _ इस्तेमाल करें';

  @override
  String get errorUsernameReserved =>
      'यह यूज़रनेम नहीं रखा जा सकता। कोई दूसरा चुनें।';

  @override
  String get errorUsernameTooSoon =>
      'यूज़रनेम 14 दिन में एक बार ही बदल सकते हैं।';

  @override
  String get errorNumberFull =>
      'इस नंबर पर पहले से 3 अकाउंट हैं। दूसरा नंबर या अपना ईमेल इस्तेमाल करें।';

  @override
  String get errorPasswordShort => 'कम से कम 8 अक्षर इस्तेमाल करें।';

  @override
  String get errorSmsNotReady =>
      'SMS कोड अभी तैयार नहीं हैं। ईमेल या Google से साइन अप करें।';

  @override
  String get errorEmailInvalid => 'ईमेल पता जाँच लें।';

  @override
  String get errorSmsFailed => 'SMS नहीं भेज पाए। नंबर जाँचकर फिर कोशिश करें।';

  @override
  String get forgotPassword => 'पासवर्ड भूल गए?';

  @override
  String get forgotPasswordTitle => 'नया पासवर्ड बनाएं';

  @override
  String get forgotPasswordSubtitle =>
      'अपना यूज़रनेम, फ़ोन या ईमेल डालें। हम आपको एक कोड भेजेंगे।';

  @override
  String get resetCodeSentSms =>
      'हमने आपके अकाउंट के फ़ोन नंबर पर कोड भेजा है।';

  @override
  String get resetCodeSentEmail => 'हमने आपके अकाउंट के ईमेल पर कोड भेजा है।';

  @override
  String get saveNewPassword => 'नया पासवर्ड सेव करें';

  @override
  String get resetChooseAccount =>
      'इस नंबर पर एक से ज़्यादा अकाउंट हैं। कौन सा?';

  @override
  String get resetAccountWithoutUsername => 'बिना यूज़रनेम वाला अकाउंट';

  @override
  String get errorEmailFailed =>
      'ईमेल नहीं भेज पाए। कुछ मिनट बाद फिर कोशिश करें।';

  @override
  String get confirmPasswordLabel => 'पासवर्ड दोबारा डालें';

  @override
  String get errorPasswordsDontMatch => 'दोनों पासवर्ड एक जैसे नहीं हैं';

  @override
  String get currentPasswordLabel => 'अभी का पासवर्ड';

  @override
  String get errorWrongCurrentPassword =>
      'यह आपका अभी का पासवर्ड नहीं है। फिर कोशिश करें, या \"पासवर्ड भूल गए?\" दबाएँ।';

  @override
  String get lensCompanies => 'कंपनियाँ';

  @override
  String get workWithUs => 'हमारे साथ काम करें';

  @override
  String get associateRequested => 'अनुरोध भेजा';

  @override
  String get acceptInvite => 'न्योता मानें';

  @override
  String get declineInvite => 'मना करें';

  @override
  String get youWorkHere => 'आप यहाँ काम करते हैं';

  @override
  String get leaveCompanyTitle => 'यह कंपनी छोड़ें?';

  @override
  String get leaveCompanyBody =>
      'आप इसके ऑफ़र और टारगेट में हिस्सा नहीं ले पाएंगे।';

  @override
  String get leaveCompanyButton => 'छोड़ें';

  @override
  String get associateJoined => 'अब आप एसोसिएट हैं';

  @override
  String get associateRequestSent => 'अनुरोध भेजा गया। कंपनी जवाब देगी।';

  @override
  String get offerAssociatesOnly => 'सिर्फ़ इस कंपनी के एसोसिएट के लिए';

  @override
  String notifyCompanyInvite(String name) {
    return '$name ने आपको अपनी कंपनी के साथ काम करने का न्योता दिया। देखने के लिए टैप करें';
  }

  @override
  String get chooseAccountTitle => 'कौन सा अकाउंट खोलें?';

  @override
  String get chooseAccountSubtitle =>
      'इस Gmail पर एक से ज़्यादा ProCap अकाउंट हैं।';

  @override
  String get chooseAccountNew => 'नया अकाउंट बनाएँ';

  @override
  String get addEmailTitle => 'अपना Gmail जोड़ें';

  @override
  String get addEmailSubtitle =>
      'हम इस पर एक कोड भेजेंगे। फिर आप इस Gmail से साइन इन कर सकेंगे।';

  @override
  String emailCodeSent(String email) {
    return 'हमने $email पर कोड भेजा है।';
  }

  @override
  String get addEmailButton => 'Gmail जोड़ें';

  @override
  String get emailAdded => 'Gmail जुड़ गया';

  @override
  String get errorEmailFull => 'इस Gmail पर पहले से 3 ProCap अकाउंट हैं।';

  @override
  String get errorHasEmail => 'इस अकाउंट का अपना ईमेल पहले से है।';

  @override
  String get errorSignInAgain => 'यह अकाउंट खोलने के लिए फिर से साइन इन करें।';

  @override
  String get coursesTitle => 'कोर्स';

  @override
  String get coursesLockedTitle => 'कोर्स बेचने के लिए प्लैटिनम तक पहुँचें';

  @override
  String get coursesLockedBody =>
      'दूसरे एसोसिएट को अपनी जानकारी सिखाएँ और कमाएँ। कोर्स बेचना लेवल 5, प्लैटिनम पर खुलता है।';

  @override
  String coursesPointsOf(int points, int goal) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);
    final intl.NumberFormat goalNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String goalString = goalNumberFormat.format(goal);

    return '$goalString में से $pointsString पॉइंट';
  }

  @override
  String coursesPointsLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString पॉइंट बाकी',
      one: '1 पॉइंट बाकी',
    );
    return '$_temp0';
  }

  @override
  String get coursesHowToEarn => 'पॉइंट कैसे कमाएँ देखें';

  @override
  String get coursesIdeasLocked => 'आप क्या सिखा सकते हैं';

  @override
  String get coursesStudioTitle => 'आप कोर्स बेच सकते हैं';

  @override
  String get coursesStudioBody =>
      'आप प्लैटिनम पर पहुँच गए। अपनी जानकारी से कोर्स बनाएँ, उसकी कीमत रखें और देखें कौन सीख रहा है।';

  @override
  String get coursesCreate => 'कोर्स बनाएँ';

  @override
  String get coursesYours => 'आपके कोर्स';

  @override
  String get coursesNoneYet =>
      'अभी कोई कोर्स नहीं। आपका पहला कोर्स यहाँ दिखेगा।';

  @override
  String get coursesWhatUnlocks => 'प्लैटिनम पर क्या खुलता है';

  @override
  String get coursesPerkCreate => 'वीडियो पाठ और टेस्ट के साथ कोर्स बनाएँ';

  @override
  String get coursesPerkPrice => 'अपनी कीमत खुद रखें';

  @override
  String get coursesPerkStudents => 'अपने छात्र, उनके स्कोर और अपनी कमाई देखें';

  @override
  String get coursesIdeas => 'सिखाने के आइडिया';

  @override
  String get coursesIdeaRera => 'नए एसोसिएट के लिए RERA की बुनियादी बातें';

  @override
  String get coursesIdeaLoans => 'होम लोन, कदम दर कदम';

  @override
  String get coursesIdeaSiteVisit => 'बढ़िया साइट विज़िट कैसे कराएँ';

  @override
  String get coursesIdeaClosing => 'पहली कॉल से डील पक्की होने तक';

  @override
  String get coursesIdeaPapers => 'प्रॉपर्टी के कागज़ आसान भाषा में';

  @override
  String get coursesIdeaPlots => 'प्लॉट और ज़मीन: क्या जाँचें';

  @override
  String get coursesIdeaPricing => 'प्रॉपर्टी की सही कीमत कैसे तय करें';

  @override
  String get coursesIdeaSocial => 'WhatsApp और Instagram पर बिक्री';

  @override
  String get coursesIdeaRental => 'घर और दुकान किराए पर देना';

  @override
  String coursesLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पाठ',
      one: '1 पाठ',
    );
    return '$_temp0';
  }

  @override
  String get newCourseTitle => 'नया कोर्स';

  @override
  String get courseCoverAdd => 'कवर फ़ोटो जोड़ें';

  @override
  String get courseNameLabel => 'कोर्स का नाम';

  @override
  String get courseAboutLabel => 'लोग क्या सीखेंगे';

  @override
  String get coursePriceLabel => 'कीमत';

  @override
  String get coursePriceHelper => '0 रखने पर कोर्स फ़्री होगा';

  @override
  String get coursePriceTooHigh => 'ज़्यादा से ज़्यादा ₹50,000';

  @override
  String get courseLessonsHeading => 'पाठ';

  @override
  String get courseLessonsHint =>
      'हर पाठ के लिए 5 मिनट तक का वीडियो जोड़ें और उसका नाम लिखें।';

  @override
  String get courseLessonTooLong =>
      'यह वीडियो 5 मिनट से लंबा है। छोटा वीडियो चुनें।';

  @override
  String get courseAddLesson => 'पाठ जोड़ें';

  @override
  String get coursePreparingVideo => 'वीडियो तैयार हो रहा है…';

  @override
  String courseLessonName(int number) {
    return 'पाठ $number का नाम';
  }

  @override
  String get courseRemoveLesson => 'पाठ हटाएँ';

  @override
  String get courseNotReady =>
      'कवर, नाम, लोग क्या सीखेंगे और कम से कम एक नाम वाला पाठ जोड़ें।';

  @override
  String get courseSend => 'मंज़ूरी के लिए भेजें';

  @override
  String get courseSending => 'भेज रहे हैं…';

  @override
  String get courseSent =>
      'मंज़ूरी के लिए भेज दिया। ProCap टीम के जाँचने पर हम आपको बताएँगे।';

  @override
  String get courseFree => 'फ़्री';

  @override
  String coursePrice(int rupees) {
    final intl.NumberFormat rupeesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String rupeesString = rupeesNumberFormat.format(rupees);

    return '₹$rupeesString';
  }

  @override
  String get coursesNoneApproved =>
      'अभी कोई कोर्स नहीं। प्लैटिनम सदस्यों के मंज़ूर कोर्स यहाँ दिखेंगे।';

  @override
  String get courseNotFound => 'यह कोर्स उपलब्ध नहीं है।';

  @override
  String get courseBuyingSoon =>
      'कोर्स खरीदना जल्द आ रहा है। तब तक सिर्फ़ फ़्री कोर्स चलेंगे।';

  @override
  String get courseWaiting => 'ProCap टीम की मंज़ूरी का इंतज़ार';

  @override
  String get courseLive => 'मंज़ूर: Explore में दिख रहा है';

  @override
  String courseRejected(String reason) {
    return 'मंज़ूर नहीं हुआ: $reason';
  }

  @override
  String get notifyCourseApproved =>
      'आपका कोर्स मंज़ूर हो गया। अब यह Explore में दिख रहा है।';

  @override
  String get notifyCourseRejected =>
      'आपका कोर्स मंज़ूर नहीं हुआ। वजह देखने के लिए टैप करें।';

  @override
  String nearbyRadius(int km) {
    return '$km किमी';
  }

  @override
  String get searchPeopleByName => 'किसी को भी नाम से खोजें';

  @override
  String get searchNoPeople => 'इस नाम से कोई नहीं मिला';

  @override
  String get groupInvites => 'ग्रुप के न्योते';

  @override
  String groupInviteFrom(String name) {
    return '$name ने आपको बुलाया है';
  }

  @override
  String get groupInviteJoin => 'जुड़ें';

  @override
  String get groupInviteDecline => 'मना करें';

  @override
  String get groupInviteDeclined => 'न्योता मना किया';

  @override
  String get groupInvitesEmpty => 'अभी कोई ग्रुप न्योता नहीं';

  @override
  String groupInvitesSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लोगों को जुड़ने का न्योता भेजा',
      one: '1 व्यक्ति को जुड़ने का न्योता भेजा',
    );
    return '$_temp0';
  }

  @override
  String notifyGroupInvite(String name) {
    return '$name ने आपको एक ग्रुप में बुलाया है';
  }

  @override
  String get notifySettingGroupInvites => 'ग्रुप के न्योते';

  @override
  String get replySent => 'जवाब भेज दिया';
}
