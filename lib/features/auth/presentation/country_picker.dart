import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/countries.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Searchable country sheet for the phone field.
Future<Country?> showCountryPicker(BuildContext context, Country selected) {
  return showAppSheet<Country>(
    context: context,
    isScrollControlled: true,
    child: _CountryPicker(selected: selected),
  );
}

class _CountryPicker extends StatefulWidget {
  const _CountryPicker({required this.selected});

  final Country selected;

  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final languageCode = Localizations.localeOf(context).languageCode;
    final results = Countries.search(_query, languageCode);

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.md,
            ),
            child: Column(
              children: [
                Text(
                  l10n.country,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: l10n.searchCountry,
                    prefixIcon: Icon(
                      Icons.search,
                      size: 20,
                      color: palette.mutedText,
                    ),
                    fillColor: palette.surface2,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: results.length,
              itemBuilder: (context, i) {
                final country = results[i];
                final isSelected = country == widget.selected;
                return ListTile(
                  leading: Text(
                    country.flag,
                    style: const TextStyle(fontSize: 26),
                  ),
                  title: Text(country.name(languageCode)),
                  trailing: Text(
                    '+${country.dialCode}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isSelected ? palette.primary : palette.mutedText,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  selected: isSelected,
                  onTap: () => Navigator.pop(context, country),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
