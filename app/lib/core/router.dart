import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/business/business_screen.dart';
import '../features/auth/auth_service.dart';
import '../features/auth/code_screen.dart';
import '../features/auth/login_details_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/companies/company_screen.dart';
import '../features/companies/contact_requests_screen.dart';
import '../features/companies/explore_city_screen.dart';
import '../features/friends_map/friends_map_screen.dart';
import '../features/friends_map/hide_from_screen.dart';
import '../features/consent/consent_screen.dart';
import '../features/consent/privacy_choices_screen.dart';
import '../features/account/account_screens.dart';
import '../features/chat/chat_cache.dart';
import '../features/chat/chat_screen.dart';
import '../features/chat/chats_screen.dart';
import '../features/chat/group_info_screen.dart';
import '../features/chat/new_group_screen.dart';
import '../features/feed/comments_screen.dart';
import '../features/games/games_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/invites/invite_link_screen.dart';
import '../features/invites/invite_repository.dart';
import '../features/tours/tours_screen.dart';
import '../features/groups/group_forms.dart';
import '../features/groups/group_members_screen.dart';
import '../features/groups/group_screen.dart';
import '../features/groups/groups_screen.dart';
import '../features/groups/thread_screen.dart';
import '../features/levels/leaderboard_screen.dart';
import '../features/levels/levels_screen.dart';
import '../features/levels/points_history_screen.dart';
import '../features/network/network_screen.dart';
import '../features/network/follow_requests_screen.dart';
import '../features/notifications/notification_settings_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/feed/explore_screen.dart';
import '../features/feed/feed_screen.dart';
import '../features/feed/new_post_screen.dart';
import '../features/onboarding/language_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/starting_screen.dart';
import '../features/profile/appearance_screen.dart';
import '../features/questions/ask_question_screen.dart';
import '../features/questions/question_screen.dart';
import '../features/search/search_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/person_screen.dart';
import '../features/profile/profile_providers.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/saved_screen.dart';
import '../features/feed/my_boosts_screen.dart';
import '../features/profile/settings_screen.dart';
import '../features/profile/profile_view.dart';
import '../features/verification/verification_screen.dart';
import '../features/onboarding/setup_status.dart';
import 'app_tab.dart';
import 'home_shell.dart';
import 'language.dart';
import 'theme/app_theme.dart';

/// First-run steps, in order. The router keeps a person on the first step they have not finished.
abstract final class SetupPath {
  static const language = '/language';
  static const login = '/login';
  static const signup = '/signup';
  static const starting = '/starting';
  static const loginDetails = '/account-setup';
  static const consent = '/consent';
  static const onboarding = '/onboarding';
  static const restoreAccount = '/restore-account';

  static const all = [language, login, signup, starting, loginDetails, consent, onboarding, restoreAccount];
}

final routerProvider = Provider<GoRouter>((ref) {
  // Re-check the redirect whenever anything it depends on changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen(languageProvider, (_, _) => refresh.value++);
  ref.listen(authChangesProvider, (_, _) => refresh.value++);
  ref.listen(setupStatusProvider, (_, _) => refresh.value++);
  forgetChatsOnSignOut(ref);

  final router = GoRouter(
    initialLocation: AppTab.home.path,
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref, state.matchedLocation),
    routes: [
      GoRoute(path: SetupPath.language, builder: (context, state) => const LanguageScreen()),
      GoRoute(
        path: SetupPath.login,
        builder: (context, state) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'phone',
            builder: (context, state) => const PhoneScreen(),
            routes: [
              GoRoute(
                path: 'code',
                // Without a phone number (e.g. an old link) there is nothing to verify: back to the number.
                redirect: (context, state) => state.extra is String ? null : '/login/phone',
                builder: (context, state) => CodeScreen(sentTo: state.extra! as String),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: SetupPath.signup,
        builder: (context, state) => const SignupScreen(),
        routes: [
          GoRoute(
            path: 'phone',
            redirect: (context, state) => state.extra is String ? null : SetupPath.signup,
            builder: (context, state) =>
                LoginDetailsScreen(mode: LoginDetailsMode.newPhoneAccount, phoneE164: state.extra! as String),
          ),
          GoRoute(
            path: 'email',
            redirect: (context, state) => state.extra is String ? null : SetupPath.signup,
            builder: (context, state) => CodeScreen(sentTo: state.extra! as String, isEmail: true),
          ),
        ],
      ),
      GoRoute(path: SetupPath.starting, builder: (context, state) => const StartingScreen()),
      GoRoute(
        path: SetupPath.loginDetails,
        builder: (context, state) => const LoginDetailsScreen(mode: LoginDetailsMode.firstTime),
      ),
      GoRoute(path: SetupPath.consent, builder: (context, state) => const ConsentScreen()),
      GoRoute(path: SetupPath.onboarding, builder: (context, state) => const OnboardingScreen()),
      GoRoute(path: SetupPath.restoreAccount, builder: (context, state) => const RestoreAccountScreen()),
      // A chat covers the tabs, like WhatsApp, and Back returns to wherever it was opened from.
      // Someone's profile opened from a chat (which covers the tabs) also covers the tabs: pushing a tab's route from
      // outside the tab shell would clash with the shell's own pages.
      GoRoute(path: '/people/:userId', builder: (context, state) => PersonScreen(userId: state.pathParameters['userId']!)),
      // An invite link (a profile link on a share card) that opened the app.
      GoRoute(path: '/u/:code', builder: (context, state) => InviteLinkScreen(code: state.pathParameters['code']!)),
      GoRoute(path: '/chats/new-group', builder: (context, state) => const NewGroupScreen()),
      GoRoute(path: '/chats/company-requests', builder: (context, state) => const ContactRequestsScreen()),
      GoRoute(
        path: '/chats/:conversationId',
        builder: (context, state) => ChatScreen(conversationId: state.pathParameters['conversationId']!),
        routes: [
          GoRoute(path: 'info', builder: (context, state) => GroupInfoScreen(conversationId: state.pathParameters['conversationId']!)),
        ],
      ),
      // Chats and your profile open from the top bar and cover the tabs, like WhatsApp's chat list and Instagram's
      // profile. Their paths stay '/chat' and '/profile/...', so links and notifications keep working.
      GoRoute(path: '/chat', builder: (context, state) => const ChatsScreen()),
      GoRoute(
        path: '/profile',
        builder: (context, state) => ProfileScreen(openTeam: state.uri.queryParameters['tab'] == 'team'),
        routes: _profileRoutes,
      ),
      // Each tab keeps its own navigation stack, like Instagram and WhatsApp.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          for (final tab in AppTab.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, state) => _screenFor(tab),
                  routes: _subRoutesFor(tab),
                ),
              ],
            ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

String? _redirect(Ref ref, String location) {
  String? stayOn(String path) => location == path || location.startsWith('$path/') ? null : path;

  // An invite link opened before setup finished: keep its code so finishing setup records who invited them.
  final inviteCode = inviteCodeFromLink(location);
  if (inviteCode != null && ref.read(setupStatusProvider).value != SetupStatus.complete) {
    ref.read(inviteRepositoryProvider).rememberLink(inviteCode);
  }

  if (ref.read(languageProvider) == null) return stayOn(SetupPath.language);
  if (!ref.read(authServiceProvider).isSignedIn) {
    final signingUp = location == SetupPath.signup || location.startsWith('${SetupPath.signup}/');
    return signingUp ? null : stayOn(SetupPath.login);
  }

  final setupStatus = ref.read(setupStatusProvider);
  if (setupStatus.isLoading || setupStatus.hasError) return stayOn(SetupPath.starting);
  if (setupStatus.value == SetupStatus.needsLoginDetails) return stayOn(SetupPath.loginDetails);
  if (setupStatus.value == SetupStatus.needsConsent) return stayOn(SetupPath.consent);
  if (setupStatus.value == SetupStatus.accountDeleted) return stayOn(SetupPath.restoreAccount);
  if (setupStatus.value == SetupStatus.needsProfile) return stayOn(SetupPath.onboarding);

  // Setup finished: setup screens are no longer reachable.
  final onSetupScreen = SetupPath.all.any((path) => location == path || location.startsWith('$path/'));
  return onSetupScreen ? AppTab.home.path : null;
}

List<RouteBase> _subRoutesFor(AppTab tab) => switch (tab) {
      // Someone else's profile opens from the feed and other lists, so it lives under Home.
      AppTab.home => [
          GoRoute(
            path: 'new-post',
            // Photos picked in the + menu come along as the route's extra.
            builder: (context, state) => NewPostScreen(initialPhotos: state.extra is List<Uint8List> ? state.extra as List<Uint8List> : const []),
          ),
          GoRoute(path: 'tags/:tag', builder: (context, state) => TagScreen(tag: state.pathParameters['tag']!)),
          GoRoute(
            path: 'posts/:postId/comments',
            builder: (context, state) =>
                CommentsScreen(postId: state.pathParameters['postId']!, feedTag: state.uri.queryParameters['tag']),
          ),
          GoRoute(path: 'people/:userId', builder: (context, state) => PersonScreen(userId: state.pathParameters['userId']!)),
          // A company post's page opens from the feed.
          GoRoute(path: 'companies/:companyId', builder: (context, state) => CompanyScreen(companyId: state.pathParameters['companyId']!)),
          GoRoute(
            path: 'notifications',
            builder: (context, state) => const NotificationsScreen(),
            routes: [GoRoute(path: 'follow-requests', builder: (context, state) => const FollowRequestsScreen())],
          ),
          GoRoute(path: 'questions/new', builder: (context, state) => const AskQuestionScreen()),
          GoRoute(path: 'questions/:questionId', builder: (context, state) => QuestionScreen(questionId: state.pathParameters['questionId']!)),
        ],
      _ => [],
    };

final List<RouteBase> _profileRoutes = [
      GoRoute(path: 'edit', builder: (context, state) => const _EditOwnProfileRoute()),
      GoRoute(path: 'settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: 'saved', builder: (context, state) => const SavedScreen()),
      GoRoute(path: 'boosts', builder: (context, state) => const MyBoostsScreen()),
      GoRoute(
        path: 'levels',
        builder: (context, state) => const LevelsScreen(),
        routes: [
          GoRoute(path: 'leaderboard', builder: (context, state) => const LeaderboardScreen()),
          GoRoute(path: 'points', builder: (context, state) => const PointsHistoryScreen()),
        ],
      ),
      // Create new under your thoughts writes a post without leaving your profile.
      GoRoute(
        path: 'new-post',
        builder: (context, state) => NewPostScreen(initialPhotos: state.extra is List<Uint8List> ? state.extra as List<Uint8List> : const []),
      ),
      GoRoute(path: 'appearance', builder: (context, state) => const AppearanceScreen()),
      GoRoute(path: 'username', builder: (context, state) => const LoginDetailsScreen(mode: LoginDetailsMode.changeUsername)),
      GoRoute(path: 'password', builder: (context, state) => const LoginDetailsScreen(mode: LoginDetailsMode.changePassword)),
      GoRoute(path: 'privacy', builder: (context, state) => const PrivacyChoicesScreen()),
      GoRoute(path: 'insights', builder: (context, state) => const InsightsScreen()),
      GoRoute(path: 'verify', builder: (context, state) => const VerificationScreen()),
      GoRoute(path: 'business', builder: (context, state) => const BusinessScreen()),
      GoRoute(path: 'network', builder: (context, state) => const NetworkScreen()),
      GoRoute(path: 'explore', builder: (context, state) => const ExploreCityScreen()),
      GoRoute(path: 'search', builder: (context, state) => const SearchScreen()),
      GoRoute(
        path: 'friends-map',
        builder: (context, state) => const FriendsMapScreen(),
        routes: [GoRoute(path: 'hidden', builder: (context, state) => const HideFromScreen())],
      ),
      GoRoute(path: 'companies/:companyId', builder: (context, state) => CompanyScreen(companyId: state.pathParameters['companyId']!)),
      GoRoute(path: 'delete-account', builder: (context, state) => const DeleteAccountScreen()),
      GoRoute(path: 'notifications', builder: (context, state) => const NotificationSettingsScreen()),
      GoRoute(
        path: 'groups',
        builder: (context, state) => const GroupsScreen(),
        routes: [
          GoRoute(path: 'new', builder: (context, state) => NewCommunityGroupScreen(parentId: state.uri.queryParameters['parent'])),
          GoRoute(
            path: ':groupId',
            builder: (context, state) => GroupScreen(groupId: state.pathParameters['groupId']!),
            routes: [
              GoRoute(path: 'members', builder: (context, state) => GroupMembersScreen(groupId: state.pathParameters['groupId']!)),
              GoRoute(path: 'new-thread', builder: (context, state) => NewThreadScreen(groupId: state.pathParameters['groupId']!)),
              GoRoute(
                path: 'threads/:threadId',
                builder: (context, state) =>
                    ThreadScreen(groupId: state.pathParameters['groupId']!, threadId: state.pathParameters['threadId']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: 'people/:userId', builder: (context, state) => PersonScreen(userId: state.pathParameters['userId']!)),
];

/// Opens the edit screen with the person's loaded profile.
class _EditOwnProfileRoute extends ConsumerWidget {
  const _EditOwnProfileRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider).value;
    return profile == null
        ? const Scaffold(body: Padding(padding: EdgeInsets.all(Spacing.x6), child: ProfileViewSkeleton()))
        : EditProfileScreen(profile: profile);
  }
}

Widget _screenFor(AppTab tab) => switch (tab) {
      AppTab.home => const FeedScreen(),
      AppTab.explore => const ExploreScreen(),
      AppTab.tours => const ToursScreen(),
      AppTab.games => const GamesScreen(),
    };
