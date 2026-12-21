import 'package:fabric_flutter/component/filter_menu.dart';
import 'package:fabric_flutter/component/input_data.dart';
import 'package:fabric_flutter/helper/app_localizations_delegate.dart';
import 'package:fabric_flutter/serialized/filter_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

/// Pumps [child] with a loaded localization delegate for [locale].
///
/// A bare [MaterialApp] would fall back to an unloaded [AppLocalizations] whose
/// lookups return the raw key, so the operator labels would never resolve.
Widget _wrapLocalized(Widget child, Locale locale) => MaterialApp(
  locale: locale,
  supportedLocales: [locale],
  localizationsDelegates: const [
    AppLocalizationsDelegate(locales: {}),
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: Scaffold(body: child),
);

/// Sizes the test surface so the operator view can build every option.
///
/// The suggestions are rendered by a lazy list, so options below the fold are
/// never built and cannot be found or tapped at the default 800x600 surface.
void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Opens the operator [SearchAnchor] inside [FilterMenuOptionData].
Future<void> _openOperatorView(WidgetTester tester) async {
  await tester.tap(find.byType(TextFormField).first);
  await tester.pumpAndSettle();
}

void main() {
  group('FilterMenu', () {
    testWidgets('should render an active filter chip with its label', (
      tester,
    ) async {
      // Arrange
      final data = [
        FilterData(
          id: 'name',
          label: 'Name',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'Bob',
          index: 0,
        ),
      ];

      // Act
      await tester.pumpWidget(_wrap(FilterMenu(data: data, onChange: (_) {})));
      await tester.pumpAndSettle();

      // Assert
      expect(find.textContaining('Name'), findsOneWidget);
    });

    testWidgets('should refresh the mirror when the parent swaps data', (
      tester,
    ) async {
      // Arrange
      FilterData active(String label) => FilterData(
        id: 'name',
        label: label,
        type: InputDataType.string,
        operator: FilterOperator.equal,
        value: 'Bob',
        index: 0,
      );

      // Act
      await tester.pumpWidget(
        _wrap(FilterMenu(data: [active('Name')], onChange: (_) {})),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _wrap(FilterMenu(data: [active('Fullname')], onChange: (_) {})),
      );
      await tester.pumpAndSettle();

      // Assert — didUpdateWidget -> _update propagated the new label
      expect(find.textContaining('Fullname'), findsOneWidget);
      expect(find.textContaining('Name '), findsNothing);
    });

    testWidgets('should render a pending filter as an add control', (
      tester,
    ) async {
      // Arrange
      final data = [
        FilterData(id: 'name', label: 'Name', type: InputDataType.string),
      ];

      // Act
      await tester.pumpWidget(_wrap(FilterMenu(data: data, onChange: (_) {})));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(SearchAnchor), findsOneWidget);
    });
  });

  group('FilterMenuOptionData', () {
    testWidgets('should build the operator editor without errors', (
      tester,
    ) async {
      // Arrange
      final data = FilterData(
        id: 'age',
        label: 'Age',
        type: InputDataType.int,
        operator: FilterOperator.equal,
        value: '18',
      );

      // Act
      await tester.pumpWidget(
        _wrap(FilterMenuOptionData(data: data, onChange: (_) {})),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(FilterMenuOptionData), findsOneWidget);
    });

    testWidgets('should not renumber filter indexes during build', (
      tester,
    ) async {
      // Arrange: indexes are assigned by FilterHelper, where a non-positive
      // value means "unset", so build must leave them untouched.
      final data = [
        FilterData(
          id: 'name',
          label: 'Name',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'Bob',
          index: 3,
        ),
        FilterData(
          id: 'city',
          label: 'City',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'Lima',
          index: 7,
        ),
      ];

      // Act
      await tester.pumpWidget(_wrap(FilterMenu(data: data, onChange: (_) {})));
      await tester.pumpAndSettle();

      // Assert
      expect(data.map((filter) => filter.index).toList(), [3, 7]);
    });
  });

  /// Parameterizes the multi-value operator coverage so `whereIn` and
  /// `whereNotIn` are proven to expose the same localized UI affordances.
  ///
  /// Both operators are offered by the same operator lists and share the
  /// multi-value editor, so each UI expectation is asserted once per operator.
  for (final entry in const <(String, FilterOperator, String, String, String)>[
    ('whereIn', FilterOperator.whereIn, 'In', 'En', 'In'),
    ('whereNotIn', FilterOperator.whereNotIn, 'Not in', 'No en', 'Not in'),
  ]) {
    final (operatorName, operator, enLabel, esLabel, chipLabel) = entry;

    group('FilterMenu $operatorName', () {
      testWidgets('should offer and select the localized $enLabel operator', (
        tester,
      ) async {
        // Arrange
        _useTallSurface(tester);
        FilterData? emitted;
        final data = FilterData(
          id: 'name',
          label: 'Name',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'Bob',
        );

        await tester.pumpWidget(
          _wrapLocalized(
            FilterMenuOptionData(
              data: data,
              onChange: (value) => emitted = value,
            ),
            const Locale('en', 'US'),
          ),
        );
        await tester.pumpAndSettle();

        // Act
        await _openOperatorView(tester);

        // Assert — the enum name resolves through the localization map
        expect(find.text(enLabel), findsOneWidget);
        expect(find.text(operatorName), findsNothing);

        // Act — select it
        await tester.tap(find.text(enLabel));
        await tester.pumpAndSettle();

        // Assert — the draft switches operator and exposes the editor
        expect(emitted, isNull);
        expect(find.text('Add Value'), findsOneWidget);

        // Act — commit the draft
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        // Assert
        expect(emitted?.operator, operator);
      });

      testWidgets('should offer and select the localized $esLabel operator', (
        tester,
      ) async {
        // Arrange
        _useTallSurface(tester);
        FilterData? emitted;
        final data = FilterData(
          id: 'name',
          label: 'Name',
          type: InputDataType.string,
          operator: FilterOperator.equal,
          value: 'Bob',
        );

        await tester.pumpWidget(
          _wrapLocalized(
            FilterMenuOptionData(
              data: data,
              onChange: (value) => emitted = value,
            ),
            const Locale('es', 'ES'),
          ),
        );
        await tester.pumpAndSettle();

        // Act
        await _openOperatorView(tester);

        // Assert — Spanish label resolves, and no raw enum name leaks
        expect(find.text(esLabel), findsOneWidget);
        expect(find.text(operatorName), findsNothing);

        // Act
        await tester.tap(find.text(esLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Aplicar'));
        await tester.pumpAndSettle();

        // Assert
        expect(emitted?.operator, operator);
      });

      testWidgets('should accept more than one value for $operatorName', (
        tester,
      ) async {
        // Arrange
        _useTallSurface(tester);
        final data = FilterData(
          id: 'name',
          label: 'Name',
          type: InputDataType.string,
          operator: operator,
          value: ['Bob'],
        );

        await tester.pumpWidget(
          _wrapLocalized(
            FilterMenuOptionData(data: data, onChange: (_) {}),
            const Locale('en', 'US'),
          ),
        );
        await tester.pumpAndSettle();

        // Assert — the existing value is editable and more can be added
        expect(find.text('Value 1'), findsOneWidget);
        expect(find.text('Add Value'), findsOneWidget);

        // Act — append a second value slot
        await tester.tap(find.text('Add Value'));
        await tester.pumpAndSettle();

        // Assert — both value slots are editable, proving multi-value support
        expect(find.text('Value 1'), findsOneWidget);
        expect(find.text('Value 2'), findsOneWidget);
      });

      testWidgets('should render a $operatorName date chip listing values', (
        tester,
      ) async {
        // Arrange
        final data = [
          FilterData(
            id: 'created',
            label: 'Created',
            type: InputDataType.date,
            operator: operator,
            value: [DateTime(2026, 1, 2), DateTime(2026, 3, 4)],
            index: 0,
          ),
        ];

        // Act
        await tester.pumpWidget(
          _wrapLocalized(
            FilterMenu(data: data, onChange: (_) {}),
            const Locale('en', 'US'),
          ),
        );
        await tester.pumpAndSettle();

        // Assert — the chip summarises the localized operator and the values
        expect(tester.takeException(), isNull);
        expect(find.textContaining(chipLabel), findsOneWidget);
        expect(find.textContaining(','), findsOneWidget);
      });
    });
  }
}
