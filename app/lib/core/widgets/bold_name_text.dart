import 'package:flutter/material.dart';

/// A sentence with a person's name in bold, like Instagram's "**Ravi** commented on your post".
class BoldNameText extends StatelessWidget {
  const BoldNameText({super.key, required this.text, required this.name, this.style});

  final String text;
  final String name;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final at = name.isEmpty ? -1 : text.indexOf(name);
    if (at < 0) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, at)),
          TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: text.substring(at + name.length)),
        ],
      ),
    );
  }
}
