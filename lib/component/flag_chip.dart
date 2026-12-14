import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../helper/app_localizations_delegate.dart';
import '../helper/density_spacing.dart';
import '../helper/iso_language.dart';

/// Formats the optional total count shown beside the language code.
///
/// Hoisted to file scope so [FlagChip] reuses a single formatter instead of
/// constructing a new [NumberFormat] on every rebuild.
final NumberFormat _flagChipDecimalFormat = NumberFormat.decimalPattern();

/// Displays a compact chip for a language, optionally with a total count.
///
/// The chip pairs an ISO language code with either its matching emoji flag or a
/// generic info icon for the special `total` bucket. This makes it suitable for
/// filters, summaries, and analytics UIs where language metadata needs to stay
/// glanceable.
///
/// [language] is the ISO-639-1 language code used to retrieve a matching flag.
/// [total] is the related number for the language, such as a contact count.
///
/// ```dart
/// FlagChip(
///   language: language,
///   total: 100,
/// );
/// ```
class FlagChip extends StatelessWidget {
  /// Creates a [FlagChip] for the given [language].
  ///
  /// Supplying [onDeleted] lets the chip participate in removable filter UIs,
  /// while omitting [total] keeps the label compact for dense layouts.
  const FlagChip({
    super.key,
    required this.language,
    this.total,
    this.onDeleted,
  });

  /// Stores the ISO-639-1 code or special summary label shown by the chip.
  final String language;

  /// Supplies an optional numeric total displayed beside the language code.
  final int? total;

  /// Runs when the chip's delete affordance is activated.
  final VoidCallback? onDeleted;

  /// Builds the chip with a localized number format and flag-style avatar.
  ///
  /// The count uses [NumberFormat.decimalPattern] so large totals remain easy to
  /// scan across locales and analytics-heavy interfaces.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locales = AppLocalizations.of(context);
    final density = DensitySpacing.of(context);
    List<Widget> items = [];
    late Widget icon;

    if (language == 'total') {
      icon = const Icon(Icons.info);
    } else {
      icon = Text(ISOLanguages.getEmoji(language) ?? '');
    }
    items.add(
      Padding(
        padding: density.only(right: 8, minHorizontal: 4),
        child: Text(language.toUpperCase()),
      ),
    );
    if (total != null) {
      items.add(
        Text(
          _flagChipDecimalFormat.format(total),
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return Chip(
      avatar: ExcludeSemantics(child: icon),
      label: Flex(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        direction: Axis.horizontal,
        children: items,
      ),
      onDeleted: onDeleted,
      deleteButtonTooltipMessage: onDeleted != null
          ? locales.get('label--remove-label', {'label': language})
          : null,
    );
  }
}
