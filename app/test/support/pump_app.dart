import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/business/business_repository.dart';
import 'package:procap/features/insights/insights_repository.dart';
import 'package:procap/features/profile/demographics_repository.dart';
import 'package:procap/features/profile/settings_screen.dart';
import 'package:procap/core/event_logger.dart';
import 'package:procap/core/file_sharer.dart';
import 'package:procap/core/preferences.dart';
import 'package:procap/core/video_picker.dart';
import 'package:procap/features/auth/auth_service.dart';
import 'package:procap/features/auth/device_repository.dart';
import 'package:procap/features/auth/email_accounts_repository.dart';
import 'package:procap/features/auth/login_repository.dart';
import 'package:procap/features/bytes/bytes_repository.dart';
import 'package:procap/features/stories/stories_repository.dart';
import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/chat/voice_recorder.dart';
import 'package:procap/features/consent/consent_kind.dart';
import 'package:procap/features/consent/consent_repository.dart';
import 'package:procap/features/feed/boosts_repository.dart';
import 'package:procap/features/feed/comments_repository.dart';
import 'package:procap/features/feed/feed_repository.dart';
import 'package:procap/features/games/games_repository.dart';
import 'package:procap/features/courses/courses_repository.dart';
import 'package:procap/features/levels/levels_repository.dart';
import 'package:procap/features/search/search_repository.dart';
import 'package:procap/features/groups/groups_repository.dart';
import 'package:procap/features/companies/companies_repository.dart';
import 'package:procap/features/friends_map/friends_map_repository.dart';
import 'package:procap/features/friends_map/friends_map_screen.dart';
import 'package:procap/features/invites/invite_repository.dart';
import 'package:procap/features/portfolio/portfolio_repository.dart';
import 'package:procap/features/moderation/report_repository.dart';
import 'package:procap/features/nearby/nearby_repository.dart';
import 'package:procap/features/nearby/places_repository.dart';
import 'package:procap/features/network/network_repository.dart';
import 'package:procap/features/network/team_repository.dart';
import 'package:procap/features/notifications/notifications_repository.dart';
import 'package:procap/features/notifications/push_notifications.dart';
import 'package:procap/features/profile/profile_repository.dart';
import 'package:procap/features/questions/questions_repository.dart';
import 'package:procap/features/tours/tour_video.dart';
import 'package:procap/features/tours/tours_repository.dart';
import 'package:procap/features/verification/verification_repository.dart';
import 'package:procap/main.dart';
import 'package:procap/features/feed/live_post_counts.dart';
import 'package:procap/core/live_signals.dart';
import 'package:procap/core/app_update/app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'fake_business_repository.dart';
import 'fake_push_messaging.dart';
import 'fake_demographics_repository.dart';
import 'fake_email_accounts_repository.dart';
import 'fake_auth_service.dart';
import 'fake_boosts_repository.dart';
import 'fake_bytes_repository.dart';
import 'fake_insights_repository.dart';
import 'fake_stories_repository.dart';
import 'fake_nearby_repository.dart';
import 'fake_places_repository.dart';
import 'fake_questions_repository.dart';
import 'fake_file_sharer.dart';
import 'fake_chat_repository.dart';
import 'fake_comments_repository.dart';
import 'fake_companies_repository.dart';
import 'fake_network_repository.dart';
import 'fake_team_repository.dart';
import 'fake_friends_map.dart';
import 'fake_portfolio_repository.dart';
import 'fake_consent_repository.dart';
import 'fake_device_repository.dart';
import 'fake_login_repository.dart';
import 'fake_event_logger.dart';
import 'fake_feed_repository.dart';
import 'fake_games_repository.dart';
import 'fake_groups_repository.dart';
import 'fake_invite_repository.dart';
import 'fake_courses_repository.dart';
import 'fake_levels_repository.dart';
import 'fake_search_repository.dart';
import 'fake_notifications_repository.dart';
import 'fake_profile_repository.dart';
import 'fake_report_repository.dart';
import 'fake_tours_repository.dart';
import 'fake_video_picker.dart';
import 'fake_voice_recorder.dart';
import 'fake_verification_repository.dart';
import 'fake_live_post_counts.dart';
import 'fake_live_signals_repository.dart';
import 'fake_app_version_source.dart';

/// The button that opens what used to be one of the five tabs: Profile and Messages (Chat) sit in the top bar now,
/// Feed (Home) in the bottom menu. Matched by tooltip, in English or Hindi.
Finder navButton(String label) => find.byTooltip(const {'Home': 'Feed', 'Chat': 'Messages', 'होम': 'फ़ीड', 'चैट': 'मैसेज'}[label] ?? label);

/// Opens the Explore tab: everyone's posts as a list (the Home feed before the Procap design moved photo posts to the
/// Feed grid).
Future<void> openExplore(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Explore'));
  await tester.pumpAndSettle();
}

/// Opens Messages from the top bar, where the Bytes row sits on top.
Future<void> openMessages(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Messages'));
  await tester.pumpAndSettle();
}

/// Opens the Feed tab's posts (For you), where the Stories row sits on top.
Future<void> openFeed(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Feed'));
  await tester.pumpAndSettle();
}

/// Opens the text post composer from Create in the bottom menu.
Future<void> openComposer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Create'));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Write a post')));
  await tester.pumpAndSettle();
}

/// Opens Profile from the top bar, then its Settings, scrolls to the row labelled [label] and taps it.
Future<void> tapInSettings(WidgetTester tester, String label) async {
  await tester.tap(navButton('Profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(OutlinedButton, 'Settings'));
  await tester.pumpAndSettle();
  // The row itself: a one-row group's heading can carry the same word (Notifications).
  final row = find.widgetWithText(ListTile, label);
  await tester.scrollUntilVisible(row, 200, scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// A low-cost Android phone's screen (360 × 780), so screens are tested at the size associates use.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Device settings of someone who has finished setup: language chosen.
const finishedSetupSettings = <String, Object>{'language': 'en'};

/// Starts the whole app the way main() does. By default the person has finished setup:
/// language chosen, signed in, core consent given, profile created.
/// Pass [savedSettings], [auth], [devices], [logins] (username and password), [consents] or [profiles] to start at an earlier step,
/// [verifications] to preset a RERA verification request, [businesses] to preset a business application, [feeds] to preset the Home feed (empty by default),
/// [comments] to preset comments, [events] to see logged events, [taps] to see recorded taps (none are recorded without it), [reports] to see reports, [chats] to preset chats, [network] to preset follows and friends, [notifications] to preset notifications, [voiceRecorder] to play recording voice notes, [groups] to preset groups, [fileSharer] to see shared files, [invites] to see invites recorded, [companies] to preset companies, [portfolio] to preset portfolios, [games] to preset the leaderboard and see reported levels, and [friendsMap] and [deviceArea] for the friends
/// map (and the Feed's Map pill), [bytes] for the Bytes row, [stories] for the Stories row, [questions] for Q&A, [nearby] for nearby postings, [places] for place names, [levels] for points and levels, [courses] for courses, [search] for the top bar's search, [team] for team trees, [boosts] for boosts of the person's own posts, [videos] for recording or choosing a video and [tours] for the
/// Tours tab (each video shows as a box labelled with its link).
Future<({FakeAuthService auth, FakeConsentRepository consents, FakeProfileRepository profiles})> pumpProCapApp(
  WidgetTester tester, {
  Map<String, Object> savedSettings = finishedSetupSettings,
  // With the opening intro, the app is pumped once and the test steps through the intro itself.
  bool intro = false,
  FakeAuthService? auth,
  FakeDeviceRepository? devices,
  FakeLoginRepository? logins,
  FakeEmailAccountsRepository? emailAccounts,
  FakeConsentRepository? consents,
  FakeProfileRepository? profiles,
  FakeVerificationRepository? verifications,
  FakeBusinessRepository? businesses,
  FakeFeedRepository? feeds,
  FakeCommentsRepository? comments,
  EventLogger? events,
  EventLogger? taps,
  FakeReportRepository? reports,
  FakeGamesRepository? games,
  FakeChatRepository? chats,
  FakeNetworkRepository? network,
  FakeNotificationsRepository? notifications,
  FakeVoiceRecorder? voiceRecorder,
  FakeGroupsRepository? groups,
  FakeFileSharer? fileSharer,
  FakeInviteRepository? invites,
  FakeCompaniesRepository? companies,
  FakePortfolioRepository? portfolio,
  FakeFriendsMapRepository? friendsMap,
  FakeDeviceArea? deviceArea,
  FakeBytesRepository? bytes,
  FakeStoriesRepository? stories,
  FakeQuestionsRepository? questions,
  FakeNearbyRepository? nearby,
  FakePlacesRepository? places,
  FakeLevelsRepository? levels,
  FakeCoursesRepository? courses,
  FakeSearchRepository? search,
  FakeToursRepository? tours,
  FakeDemographicsRepository? demographics,
  FakeTeamRepository? team,
  FakeBoostsRepository? boosts,
  FakeInsightsRepository? insights,
  FakePushMessaging? push,
  FakeVideoPicker? videos,
  FakeLiveSignalsRepository? liveSignals,
  FakeLivePostCounts? livePostCounts,
  FakeAppVersionSource? appVersion,
}) async {
  // ProCap is built for phones first: a test that did not choose a screen runs on a phone-sized one, not on the test
  // runner's 800 × 600 window, which counts as a tablet and gets the side menu.
  if (tester.view.physicalSize == const Size(2400, 1800)) usePhoneScreen(tester);
  // Report post visibility every frame instead of on a timer the test would have to wait for.
  VisibilityDetectorController.instance.updateInterval = Duration.zero;
  SharedPreferences.setMockInitialValues(savedSettings);
  final preferences = await SharedPreferences.getInstance();
  final authService = auth ?? FakeAuthService(isSignedIn: true);
  final consentRepository = consents ?? FakeConsentRepository(current: {ConsentKind.core: true});
  final profileRepository = profiles ?? FakeProfileRepository(profileExists: true);
  final insightsRepository = insights ?? FakeInsightsRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        authServiceProvider.overrideWithValue(authService),
        videoPickerProvider.overrideWithValue(videos ?? FakeVideoPicker()),
        deviceRepositoryProvider.overrideWithValue(devices ?? FakeDeviceRepository()),
        loginRepositoryProvider.overrideWithValue(logins ?? FakeLoginRepository()),
        emailAccountsRepositoryProvider.overrideWithValue(emailAccounts ?? FakeEmailAccountsRepository()),
        consentRepositoryProvider.overrideWithValue(consentRepository),
        profileRepositoryProvider.overrideWithValue(profileRepository),
        verificationRepositoryProvider.overrideWithValue(verifications ?? FakeVerificationRepository()),
        businessRepositoryProvider.overrideWithValue(businesses ?? FakeBusinessRepository()),
        feedRepositoryProvider.overrideWithValue(feeds ?? FakeFeedRepository()),
        commentsRepositoryProvider.overrideWithValue(comments ?? FakeCommentsRepository()),
        eventLoggerProvider.overrideWithValue(events ?? recordingEventLogger([])),
        tapLoggerProvider.overrideWithValue(taps),
        reportRepositoryProvider.overrideWithValue(reports ?? FakeReportRepository()),
        chatRepositoryProvider.overrideWithValue(chats ?? FakeChatRepository()),
        networkRepositoryProvider.overrideWithValue(network ?? FakeNetworkRepository()),
        notificationsRepositoryProvider.overrideWithValue(notifications ?? FakeNotificationsRepository()),
        liveSignalsRepositoryProvider.overrideWithValue(liveSignals ?? FakeLiveSignalsRepository()),
        livePostCountsRepositoryProvider.overrideWithValue(livePostCounts ?? FakeLivePostCounts()),
        if (appVersion != null) appVersionSourceProvider.overrideWithValue(appVersion),
        pushMessagingProvider.overrideWithValue(push),
        if (push != null) pushTokensProvider.overrideWithValue(FakePushTokens(push)),
        voiceRecorderProvider.overrideWithValue(voiceRecorder ?? FakeVoiceRecorder()),
        groupsRepositoryProvider.overrideWithValue(groups ?? FakeGroupsRepository()),
        gamesRepositoryProvider.overrideWithValue(games ?? FakeGamesRepository()),
        fileSharerProvider.overrideWithValue(fileSharer ?? FakeFileSharer()),
        inviteRepositoryProvider.overrideWithValue(invites ?? FakeInviteRepository()),
        companiesRepositoryProvider.overrideWithValue(companies ?? FakeCompaniesRepository()),
        portfolioRepositoryProvider.overrideWithValue(portfolio ?? FakePortfolioRepository()),
        friendsMapRepositoryProvider.overrideWithValue(friendsMap ?? FakeFriendsMapRepository()),
        deviceAreaProvider.overrideWithValue(deviceArea ?? FakeDeviceArea()),
        bytesRepositoryProvider.overrideWithValue(bytes ?? FakeBytesRepository()),
        storiesRepositoryProvider.overrideWithValue(stories ?? FakeStoriesRepository()),
        questionsRepositoryProvider.overrideWithValue(questions ?? FakeQuestionsRepository()),
        nearbyRepositoryProvider.overrideWithValue(nearby ?? FakeNearbyRepository()),
        levelsRepositoryProvider.overrideWithValue(levels ?? FakeLevelsRepository()),
        coursesRepositoryProvider.overrideWithValue(courses ?? FakeCoursesRepository()),
        searchRepositoryProvider.overrideWithValue(search ?? FakeSearchRepository()),
        demographicsRepositoryProvider.overrideWithValue(demographics ?? FakeDemographicsRepository()),
        toursRepositoryProvider.overrideWithValue(tours ?? FakeToursRepository()),
        teamRepositoryProvider.overrideWithValue(team ?? FakeTeamRepository()),
        boostsRepositoryProvider.overrideWithValue(boosts ?? FakeBoostsRepository()),
        insightsRepositoryProvider.overrideWithValue(insightsRepository),
        viewCounterProvider.overrideWithValue(
          EventLogger(batchSize: 1, isAllowed: () async => true, send: (rows) => insightsRepository.countPostViews([for (final row in rows) row['post_id']! as String])),
        ),
        // Native views cannot run in widget tests.
        tourVideoProvider.overrideWithValue((url) => Semantics(container: true, label: 'video $url', child: const SizedBox.expand())),
        mapViewProvider.overrideWithValue(({required initialCamera, required onMapCreated, required onStyleLoaded, onTap, onCameraIdle}) => MapStandIn(onCameraIdle: onCameraIdle)),
        placesRepositoryProvider.overrideWithValue(places ?? FakePlacesRepository()),
      ],
      child: ProCapApp(intro: intro),
    ),
  );
  if (!intro) await tester.pumpAndSettle();
  return (auth: authService, consents: consentRepository, profiles: profileRepository);
}
