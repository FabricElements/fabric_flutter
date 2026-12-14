import 'package:fabric_flutter/component/country_picker.dart';
import 'package:fabric_flutter/helper/app_localizations_delegate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] with a loaded localization delegate so the picker's dropdown
/// resolves its bundled labels.
Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [AppLocalizationsDelegate(locales: {})],
      supportedLocales: const [Locale('en', 'US')],
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

/// Returns the [Semantics] widgets rendered in the current tree.
Iterable<Semantics> _semantics(WidgetTester tester) =>
    tester.widgetList<Semantics>(find.byType(Semantics));

void main() {
  group('CountryPicker', () {
    group('semantics forwarding', () {
      testWidgets('should forward the semanticsLabel to the input node', (
        WidgetTester tester,
      ) async {
        // Arrange
        const label = 'Select your country';

        // Act
        await _pump(
          tester,
          CountryPicker(onChange: (_) {}, semanticsLabel: label),
        );

        // Assert
        expect(
          _semantics(tester).any((w) => w.properties.label == label),
          isTrue,
        );
      });

      testWidgets('should forward the automationKey as an identifier', (
        WidgetTester tester,
      ) async {
        // Arrange
        const key = 'profile_address_input_country';

        // Act
        await _pump(
          tester,
          CountryPicker(onChange: (_) {}, automationKey: key),
        );

        // Assert
        expect(
          _semantics(tester).any((w) => w.properties.identifier == key),
          isTrue,
        );
      });

      testWidgets('should forward the semanticHint to the input node', (
        WidgetTester tester,
      ) async {
        // Arrange
        const hint = 'Used to localize prices';

        // Act
        await _pump(
          tester,
          CountryPicker(onChange: (_) {}, semanticHint: hint),
        );

        // Assert
        expect(
          _semantics(tester).any((w) => w.properties.hint == hint),
          isTrue,
        );
      });
    });
  });
}
