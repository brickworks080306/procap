import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'city.dart';

/// Picks the person's city from the launch cities.
class CityField extends StatelessWidget {
  const CityField({super.key, required this.city, required this.onChanged});

  final City? city;
  final ValueChanged<City?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<City>(
      initialValue: city,
      // Fills the field and shortens a long city name, instead of growing past a narrow phone's edge.
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.cityLabel),
      // The same text size as the text boxes around it; a dropdown is larger by default.
      style: Theme.of(context).textTheme.bodyLarge,
      items: [for (final option in City.values) DropdownMenuItem(value: option, child: Text(option.label(l10n), overflow: TextOverflow.ellipsis))],
      onChanged: onChanged,
    );
  }
}
