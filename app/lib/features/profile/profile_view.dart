import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/login_repository.dart';
import '../network/connections_repository.dart';
import '../levels/level_path.dart';
import '../network/follow_list_screen.dart';
import 'profile.dart';
import 'profile_photo.dart';
import 'profile_repository.dart';

/// The profile card's shape while it loads.
class ProfileViewSkeleton extends StatelessWidget {
  const ProfileViewSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Skeleton(child: SkeletonBox(height: 260));
}

/// The public part of a profile as the design's navy credential card, on your own profile and on someone else's:
/// photo, share handle, name, headline, the RERA verified badge, bio, education and skills over faint contour lines.
/// [follows] adds the Followers and Following counts, each opening its list; [figures] adds the rest of the counts
/// (your own profile only), Connections opening My network; [ring] is the big round photo on the right, with its
/// label, and what tapping it does.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.profile, this.level, this.follows, this.listsOpen = true, this.figures, this.ring});

  final Profile profile;
  final FollowCounts? follows;

  /// False on a private account the reader cannot see: the counts show, as on Instagram, but the lists stay shut.
  final bool listsOpen;
  final ProfileFigures? figures;
  final ({String label, VoidCallback onTap})? ring;

  /// The person's level, 1 to 6: the outline around their photo takes its colour. Null while it loads.
  final int? level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final role = profile.headline ?? [profile.city.label(l10n), ?profile.companyName].join(' · ');
    final ring = this.ring;
    final figures = this.figures;
    final follows = this.follows;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const RadialGradient(
          center: Alignment(-0.7, -1),
          radius: 1.5,
          colors: [procapNavyGlow, procapNavy, Color(0xFF15255A)],
          stops: [0, 0.55, 1],
        ),
        boxShadow: const [BoxShadow(color: Color(0x730A1A40), blurRadius: 30, offset: Offset(0, 13), spreadRadius: -9)],
      ),
      child: CustomPaint(
        painter: const _Contours(),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _LevelOutline(
                              level: level,
                              child: PersonSquare(name: profile.fullName, photoPath: profile.photoPath, size: 42),
                            ),
                            const SizedBox(width: Spacing.x3 - 2),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _Handle(profile),
                                  Text(
                                    profile.fullName,
                                    style: const TextStyle(color: Colors.white, fontSize: 22, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.x3 - 2),
                        Text(role, style: const TextStyle(color: procapCardHeadline, fontSize: 13.5)),
                        if (profile.verified) ...[
                          const SizedBox(height: Spacing.x2),
                          DecoratedBox(
                            decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Spacing.x2 + 1, vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check, size: 14, color: procapNavy),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      l10n.reraVerified,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: procapNavy, fontSize: 12, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (ring != null) ...[
                    const SizedBox(width: Spacing.x3),
                    _BigRing(profile: profile, level: level, label: ring.label, onTap: ring.onTap),
                  ],
                ],
              ),
              if (profile.bio case final bio?) ...[
                const SizedBox(height: Spacing.x3 + 1),
                Text(bio, style: const TextStyle(color: Colors.white, fontSize: 14.5, height: 1.45)),
              ],
              if (profile.education case final education?) ...[
                const SizedBox(height: Spacing.x2),
                Text(l10n.educationValue(education), style: const TextStyle(color: procapCardHeadline, fontSize: 13.5)),
              ],
              if (profile.skills.isNotEmpty) ...[
                const SizedBox(height: Spacing.x3),
                Wrap(
                  spacing: Spacing.x2,
                  runSpacing: Spacing.x2,
                  children: [
                    for (final skill in profile.skills)
                      DecoratedBox(
                        decoration: ShapeDecoration(shape: StadiumBorder(side: BorderSide(color: procapCardLabel.withValues(alpha: 0.6)))),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: 3),
                          child: Text(skill, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500)),
                        ),
                      ),
                  ],
                ),
              ],
              if (figures != null || follows != null || profile.experienceYears != null) ...[
                const SizedBox(height: Spacing.x4 - 1),
                const Divider(height: 1, color: Color(0x33FFFFFF)),
                const SizedBox(height: Spacing.x3 - 1),
                ..._inRowsOfThree([
                  if (figures != null) _Figure(value: compactCount(figures.posts), label: l10n.profilePosts),
                  if (follows != null) ...[
                    _Figure(
                      value: compactCount(follows.followers),
                      label: l10n.followersLabel,
                      onTap: listsOpen ? () => _openList(context, followers: true) : null,
                    ),
                    _Figure(
                      value: compactCount(follows.following),
                      label: l10n.followingLabel,
                      onTap: listsOpen ? () => _openList(context, followers: false) : null,
                    ),
                  ],
                  if (profile.experienceYears case final years?) _Figure(value: l10n.yearsShort(years), label: l10n.experienceFigure),
                  if (figures != null) ...[
                    _Figure(value: compactCount(figures.answers), label: l10n.answersLabel),
                    // Your connections: opens My network, where they are listed with requests and suggestions.
                    _Figure(value: compactCount(figures.connections), label: l10n.connectionsLabel, onTap: () => context.push('/profile/network')),
                  ],
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openList(BuildContext context, {required bool followers}) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => FollowListScreen(personId: profile.id, followers: followers)),
      );
}

/// The figures three to a row, so six still fit a small phone; a short last row keeps the same column widths.
List<Widget> _inRowsOfThree(List<Widget> figures) => [
      for (var start = 0; start < figures.length; start += 3)
        Padding(
          padding: EdgeInsets.only(top: start == 0 ? 0 : Spacing.x2),
          child: Row(
            children: [
              for (var index = start; index < start + 3; index++)
                Expanded(child: index < figures.length ? figures[index] : const SizedBox.shrink()),
            ],
          ),
        ),
    ];

/// 2400 → "2.4k", as on the design's figures.
String compactCount(int count) =>
    count < 1000 ? '$count' : '${(count / 1000).toStringAsFixed(count < 10000 ? 1 : 0).replaceAll('.0', '')}k';

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label, this.onTap});

  final String value;
  final String label;

  /// Opens the list behind the count (Followers, Following).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final figure = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontFamily: procapMono, fontSize: 18, color: Colors.white)),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: procapCardLabel)),
      ],
    );
    final onTap = this.onTap;
    return Semantics(
      label: '$value $label',
      button: onTap != null,
      excludeSemantics: true,
      child: onTap == null
          ? figure
          // Its own transparent Material, so the ripple shows over the card's gradient.
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(alignment: Alignment.centerLeft, child: figure),
                ),
              ),
            ),
    );
  }
}

/// The round photo on the card, outlined in the colour of the person's level (green for Naya Saathi up to Diamond);
/// the level's name is read out, so the colour is never the only sign.
class _LevelOutline extends StatelessWidget {
  const _LevelOutline({required this.level, required this.child});

  final int? level;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final level = this.level;
    return Semantics(
      label: level == null ? null : AppLocalizations.of(context).levelName('$level'),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: CircleBorder(side: BorderSide(color: level == null ? procapCardLabel.withValues(alpha: 0.4) : levelColors[level - 1], width: 3)),
        ),
        // The border is drawn inside the box, so the photo sits within it.
        child: Padding(padding: const EdgeInsets.all(3), child: ClipOval(child: child)),
      ),
    );
  }
}

/// The big round photo in a dashed ring in the level's colour, as on the design's story ring.
class _BigRing extends StatelessWidget {
  const _BigRing({required this.profile, required this.level, required this.label, required this.onTap});

  final Profile profile;
  final int? level;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            children: [
              CustomPaint(
                painter: _DashedRing(level == null ? procapCardLabel : levelColors[level! - 1]),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ClipOval(child: PersonSquare(name: profile.fullName, photoPath: profile.photoPath, size: 90)),
                ),
              ),
              const SizedBox(height: Spacing.x1),
              Text(label, style: const TextStyle(fontSize: 11.5, color: procapCardLabel)),
            ],
          ),
        ),
      );
}

class _DashedRing extends CustomPainter {
  const _DashedRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4;
    final rect = Offset.zero & size;
    const dashes = 30;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect.deflate(1.7), i * 2 * pi / dashes, pi / dashes, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing oldDelegate) => oldDelegate.color != color;
}

/// Faint survey contour lines over the card.
class _Contours extends CustomPainter {
  const _Contours();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final centre = Offset(size.width * 0.78, size.height * 0.3);
    for (var ring = 1; ring <= 9; ring++) {
      final path = Path();
      for (var step = 0; step <= 72; step++) {
        final angle = step / 72 * 2 * pi;
        final radius = ring * 26.0 * (1 + 0.12 * sin(angle * 3 + ring) + 0.06 * cos(angle * 5));
        final point = centre + Offset(cos(angle) * radius * 1.3, sin(angle) * radius);
        step == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) => false;
}

/// @username over the name, like Instagram; the share code until the person picks a username.
class _Handle extends ConsumerWidget {
  const _Handle(this.profile);

  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handle = ref.watch(usernameProvider(profile.id)).value ?? profile.shareCode;
    if (handle == null) return const SizedBox.shrink();
    return Text('@$handle', style: const TextStyle(fontFamily: procapMono, fontSize: 12, color: procapCardLabel));
  }
}
