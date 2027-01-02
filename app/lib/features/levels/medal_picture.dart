import 'package:flutter/material.dart';

/// A medal from assets/badges/ (drawn by tool/make_badges.py) on a soft shadow; grey and faded until [earned].
/// Not read out: the text beside a medal says what it is.
class MedalPicture extends StatelessWidget {
  const MedalPicture({super.key, required this.name, required this.size, this.earned = true});

  final String name;
  final double size;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final picture = Image.asset(
      'assets/badges/$name.webp',
      width: size,
      height: size,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (!earned) {
      return Opacity(opacity: 0.45, child: ColorFiltered(colorFilter: ColorFilter.saturation(0), child: picture));
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: size * 0.12, offset: Offset(0, size * 0.06))],
      ),
      child: picture,
    );
  }
}
