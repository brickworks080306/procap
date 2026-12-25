import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// The PROCAP name in its own lettering, as in the top bar. It shrinks rather than clips where space is short.
class ProcapWordmark extends StatelessWidget {
  const ProcapWordmark({super.key, this.alignment = AlignmentDirectional.centerStart});

  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        AppLocalizations.of(context).appName.toUpperCase(),
        style: TextStyle(fontFamily: 'Audiowide', fontSize: 28, letterSpacing: 0.9, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}
