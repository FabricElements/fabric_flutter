import 'package:fabric_flutter/component/input_data.dart';
import 'package:fabric_flutter/helper/options.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

/// A minimal enum used to exercise [InputDataType.enums] value syncing.
enum _TestEnum { alpha, beta }

void main() {
  group('parseValueByInputDataType', () {
    group('phone', () {
      test('should strip formatting and prefix a single plus sign', () {
        // Arrange
        const raw = '+1 (415) 555-2671';

        // Act
        final result = parseValueByInputDataType(
          type: InputDataType.phone,
          value: raw,
        );

        // Assert
        expect(result, '+14155552671');
      });

      test('should collapse existing plus signs into one prefix', () {
        // Arrange
        const raw = '++44 20 7946 0958';

        // Act
        final result = parseValueByInputDataType(
          type: InputDataType.phone,
          value: raw,
        );

        // Assert
        expect(result, '+442079460958');
      });

      test('should return null when there are no digits', () {
        // Arrange
        const raw = '+()- ';

        // Act
        final result = parseValueByInputDataType(
          type: InputDataType.phone,
          value: raw,
        );

        // Assert
        expect(result, isNull);
      });
    });

    group('numbers', () {
      test('should parse an integer value', () {
        // Arrange & Act
        final result = parseValueByInputDataType(
          type: InputDataType.int,
          value: '42',
        );

        // Assert
        expect(result, 42);
      });

      test('should parse a double value', () {
        // Arrange & Act
        final result = parseValueByInputDataType(
          type: InputDataType.double,
          value: '3.14',
        );

        // Assert
        expect(result, 3.14);
      });
    });

    test('should return null for a null value', () {
      // Arrange & Act
      final result = parseValueByInputDataType(
        type: InputDataType.phone,
        value: null,
      );

      // Assert
      expect(result, isNull);
    });
  });

  group('InputData time field', () {
    testWidgets('should render a selected time with the shared formatter', (
      tester,
    ) async {
      // Arrange
      const time = TimeOfDay(hour: 14, minute: 30);
      final expected = DateFormat.jm().format(DateTime(1, 1, 1, 14, 30));

      // Act
      await tester.pumpWidget(
        _wrap(const InputData(value: time, type: InputDataType.time)),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(expected), findsOneWidget);
    });

    testWidgets('should dispose cleanly when removed from the tree', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        _wrap(
          const InputData(
            value: TimeOfDay(hour: 9, minute: 0),
            type: InputDataType.time,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.pumpWidget(_wrap(const SizedBox()));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
    });
  });

  group('InputData controller ownership', () {
    testWidgets('should not dispose a caller-supplied text controller', (
      tester,
    ) async {
      // Arrange — the parent owns this controller and may reuse it after the
      // field is removed, so InputData must leave it intact.
      final controller = TextEditingController(text: 'owned');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          InputData(
            value: 'owned',
            type: InputDataType.string,
            textController: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.pumpWidget(_wrap(const SizedBox()));
      await tester.pumpAndSettle();

      // Assert — touching a disposed controller throws, so this both proves the
      // controller survived and that the parent can keep using it.
      expect(tester.takeException(), isNull);
      controller.text = 'still usable';
      expect(controller.text, 'still usable');
    });

    testWidgets('should dispose an internally created text controller', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        _wrap(const InputData(value: 'local', type: InputDataType.string)),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.pumpWidget(_wrap(const SizedBox()));
      await tester.pumpAndSettle();

      // Assert — no leak is reported for the controller InputData owns.
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'should not keep the previous value as the hint after the caller clears '
      'a supplied text controller',
      (tester) async {
        // Arrange — the parent owns the controller and clears it directly
        // (for example after submitting a chat message), which does not fire
        // the field's onChanged.
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _wrap(
            InputData(
              value: '',
              type: InputDataType.string,
              hintText: 'Type a message',
              textController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Act — type (fires onChanged) then clear programmatically.
        await tester.enterText(find.byType(TextFormField), 'hello world');
        await tester.pumpAndSettle();
        controller.clear();
        await tester.pumpAndSettle();

        // Assert — the hint falls back to the default, not the stale value.
        expect(find.text('hello world'), findsNothing);
        expect(find.text('Type a message'), findsOneWidget);
      },
    );

    testWidgets('should notify onChanged when the user types into a supplied '
        'text controller', (tester) async {
      // Arrange — mirrors a chat composer: the parent owns the controller
      // and mirrors every reported change back through `value`, gating the
      // send action on the mirrored value.
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final received = <String>[];
      String hostValue = '';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => InputData(
              value: hostValue,
              type: InputDataType.string,
              textController: controller,
              onChanged: (newValue) {
                received.add(newValue?.toString() ?? '');
                setState(() => hostValue = newValue?.toString() ?? '');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act — type as a user would.
      await tester.enterText(find.byType(TextFormField), 'hello');
      await tester.pumpAndSettle();

      // Assert — the host was notified, so send-style gating works.
      expect(received, contains('hello'));
      expect(hostValue, 'hello');
    });
  });

  group('InputData didUpdateWidget', () {
    testWidgets(
      'should not schedule a post-frame callback on same-value rebuild',
      (tester) async {
        // Arrange
        await tester.pumpWidget(
          _wrap(
            const InputData(
              value: 'Ada',
              type: InputDataType.string,
              automationKey: 'field',
            ),
          ),
        );
        await tester.pumpAndSettle();
        // The initial build already ran one post-frame callback from initState.
        // Pump one more frame to flush any pending callbacks.
        await tester.pump();

        // Act — rebuild with the same value.
        await tester.pumpWidget(
          _wrap(
            const InputData(
              value: 'Ada',
              type: InputDataType.string,
              automationKey: 'field',
            ),
          ),
        );

        // Assert — no extra frame is needed; the field is still present.
        expect(find.bySemanticsIdentifier('field'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'should update the field when the parent rebuilds with a new value',
      (tester) async {
        // Arrange
        await tester.pumpWidget(
          _wrap(
            const InputData(
              value: 'Ada',
              type: InputDataType.string,
              automationKey: 'field',
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.pump(); // flush post-frame callbacks

        // Act — rebuild with a different value.
        await tester.pumpWidget(
          _wrap(
            const InputData(
              value: 'Lovelace',
              type: InputDataType.string,
              automationKey: 'field',
            ),
          ),
        );
        // The text controller is written after the frame so the enclosing form
        // is never notified mid-build; pump once to apply it.
        await tester.pump();

        // Assert — the field now shows the new value.
        expect(find.text('Lovelace'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'should show the new dropdown label on the first frame after the parent '
      'rebuilds with a new value',
      (tester) async {
        // Arrange
        final options = [
          ButtonOptions(value: 'us', label: 'United States'),
          ButtonOptions(value: 'es', label: 'Spain'),
        ];
        await tester.pumpWidget(
          _wrap(
            InputData(
              value: 'us',
              type: InputDataType.dropdown,
              automationKey: 'field',
              options: options,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('United States'), findsOneWidget);

        // Act — rebuild with a different selected option.
        await tester.pumpWidget(
          _wrap(
            InputData(
              value: 'es',
              type: InputDataType.dropdown,
              automationKey: 'field',
              options: options,
            ),
          ),
        );
        await tester.pump();

        // Assert — no extra tap is needed for the label to catch up.
        expect(find.text('Spain'), findsOneWidget);
        expect(find.text('United States'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'should clear the dropdown label when the parent clears the value',
      (tester) async {
        // Arrange
        await tester.pumpWidget(
          _wrap(
            InputData(
              value: 'us',
              type: InputDataType.dropdown,
              automationKey: 'field',
              options: [
                ButtonOptions(value: 'us', label: 'United States'),
                ButtonOptions(value: 'es', label: 'Spain'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('United States'), findsOneWidget);

        // Act — the parent rebuilds with no selection.
        await tester.pumpWidget(
          _wrap(
            InputData(
              value: null,
              type: InputDataType.dropdown,
              automationKey: 'field',
              options: [
                ButtonOptions(value: 'us', label: 'United States'),
                ButtonOptions(value: 'es', label: 'Spain'),
              ],
            ),
          ),
        );
        await tester.pump();

        // Assert — the stale label is cleared instead of lingering.
        expect(find.text('United States'), findsNothing);
        expect(find.text('Spain'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'should show the new enum label on the first frame after the parent '
      'rebuilds with a new value',
      (tester) async {
        // Arrange
        await tester.pumpWidget(
          _wrap(
            const InputData(
              value: _TestEnum.alpha,
              type: InputDataType.enums,
              automationKey: 'field',
              enums: _TestEnum.values,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('label--alpha'), findsOneWidget);

        // Act — rebuild with a different enum.
        await tester.pumpWidget(
          _wrap(
            const InputData(
              value: _TestEnum.beta,
              type: InputDataType.enums,
              automationKey: 'field',
              enums: _TestEnum.values,
            ),
          ),
        );
        await tester.pump();

        // Assert — no extra tap is needed for the label to catch up.
        expect(find.text('label--beta'), findsOneWidget);
        expect(find.text('label--alpha'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('InputData bool hint wrapping', () {
    testWidgets('should default the switch title to two lines', (tester) async {
      // Arrange & Act
      await tester.pumpWidget(
        _wrap(
          const InputData(
            value: false,
            type: InputDataType.bool,
            hintText: 'A longer compliance explanation for the toggle.',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      final title = tester.widget<Text>(
        find.text('A longer compliance explanation for the toggle.'),
      );
      expect(title.maxLines, 2);
    });

    testWidgets('should honor a custom hintMaxLines for the switch title', (
      tester,
    ) async {
      // Arrange & Act
      await tester.pumpWidget(
        _wrap(
          const InputData(
            value: false,
            type: InputDataType.bool,
            hintText: 'A longer compliance explanation for the toggle.',
            hintMaxLines: 6,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      final title = tester.widget<Text>(
        find.text('A longer compliance explanation for the toggle.'),
      );
      expect(title.maxLines, 6);
    });
  });
}
