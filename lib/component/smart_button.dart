import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../helper/agent/agent_element_binding.dart';
import '../helper/density_spacing.dart';
import '../helper/options.dart';
import '../helper/utils.dart';
import '../serialized/agent_element_snapshot.dart';

/// Builds a text button that can also expose a popup menu of related actions.
///
/// [SmartButton] lets callers describe primary and secondary actions with the
/// same [ButtonOptions] model. It is useful in app bars, toolbars, and compact
/// action rows where a single button may either navigate immediately or expand
/// into a menu depending on the provided configuration.
class SmartButton extends StatefulWidget {
  /// Creates a [SmartButton] with a required primary [button] definition.
  ///
  /// Provide [children] to turn the button into a popup-menu trigger. When
  /// [pop] is `true`, route changes replace the current route instead of pushing
  /// on top of it.
  const SmartButton({
    super.key,
    required this.button,
    this.children,
    this.redirect,
    this.brightness,
    this.pop = false,
    this.semanticsLabel,
    this.automationKey,
    this.semanticHint,
  });

  /// Describes the main visible button label, icon, and optional route.
  final ButtonOptions button;

  /// Overrides the brightness used to derive text and icon colors.
  final Brightness? brightness;

  /// Determines whether navigation should use `popAndPushNamed` instead of `pushNamed`.
  final bool pop;

  /// Supplies popup-menu entries shown after activating the main button.
  ///
  /// Supported values include [ButtonOptions], [PopupMenuDivider], and custom
  /// [PopupMenuEntry<String>] instances for advanced menu content.
  final List<dynamic>? children;

  /// Provides a reserved hook for external redirect flows.
  final Function? redirect;

  /// Overrides the label exposed to accessibility tools and autonomous agents.
  ///
  /// Falls back to [ButtonOptions.label] from [button] when `null`.
  final String? semanticsLabel;

  /// Assigns a deterministic identifier to the semantics node.
  ///
  /// Use a value following the `[RouteName]_[ContextBlock]_[ComponentType]_[ActionOrId]`
  /// naming convention. Maps to [Semantics.identifier] in the accessibility tree.
  final String? automationKey;

  /// Provides structural, non-visual instructions to autonomous agents.
  ///
  /// Maps to [Semantics.hint] in the accessibility tree.
  final String? semanticHint;

  /// Creates the mutable state used to coordinate popup-menu behavior.
  @override
  State<SmartButton> createState() => _SmartButtonState();
}

/// Holds popup-menu state for [SmartButton].
class _SmartButtonState extends State<SmartButton> {
  /// References the popup button so hover interactions can open its menu.
  final popupButtonKey = GlobalKey<State>();

  /// Builds the main button and, when configured, its popup-menu wrapper.
  ///
  /// The widget adapts its spacing for larger text scales and keeps navigation
  /// decisions local so parent widgets can pass lightweight action metadata.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final density = DensitySpacing.of(context);
    final Brightness brightness =
        widget.brightness ?? theme.colorScheme.brightness;
    final bool isDark = brightness == Brightness.dark;
    List<PopupMenuEntry<String>> buttons = [];
    // Menu entries report their selected value, so map each value back to the
    // [ButtonOptions] it came from to read per-option navigation intent.
    final Map<String, ButtonOptions> menuOptions = {};
    Color colorBase = theme.colorScheme.primary;
    Color colorIcon = theme.colorScheme.secondary;
    Color colorBaseImportant = theme.colorScheme.secondaryContainer;
    Color colorBaseSelected = theme.colorScheme.primary;
    if (isDark) {
      colorBase = Colors.white;
      // _colorIcon = Colors.white;
      // _colorIcon = theme.colorScheme.primary;
      // _colorBaseImportant = Colors.white;
    }
    TextStyle? textStyle = textTheme.titleSmall;
    double? height = kIsWeb ? 34.00 : kMinInteractiveDimension;

    if (widget.children != null) {
      for (int i = 0; i < widget.children!.length; i++) {
        dynamic item = widget.children![i];
        bool enabled = item.onTap != null || item.path != null;
        if (item is ButtonOptions) {
          TextStyle? textStyle0 = textStyle;
          if (item.selected) {
            textStyle0 = textStyle?.copyWith(color: colorBaseSelected);
          }
          if (item.important) {
            textStyle0 = textStyle?.copyWith(
              color: colorBaseImportant,
              fontWeight: FontWeight.w700,
            );
          }
          Widget content = Text(item.label, style: textStyle0);
          final String itemValue = item.path ?? item.label;
          // The menu reports the selected value, not the entry it came from, so
          // keep the originating option addressable to read its navigation mode.
          menuOptions[itemValue] = item;
          buttons.add(
            PopupMenuItem<String>(
              height: height,
              enabled: enabled,
              value: itemValue,
              textStyle: textStyle,
              onTap: () {
                if (item.onTap != null) item.onTap!();
              },
              child: content,
            ),
          );
        } else if (item is PopupMenuDivider) {
          buttons.add(item);
        } else if (item is PopupMenuEntry<String>) {
          buttons.add(item);
        }
      }
    }
    // TODO: Implement scale when possible using MediaQuery.textScalerOf(context)
    const double scale = 1;
    final double gap = scale <= 1
        ? density.gap(8)
        : lerpDouble(density.gap(8), density.gap(4), math.min(scale - 1, 1))!;

    /// Main Button
    List<Widget> mainButtonWidgets = [];
    if (widget.button.icon != null) {
      mainButtonWidgets.addAll([
        Icon(widget.button.icon, color: colorIcon),
        SizedBox(width: gap),
      ]);
    }
    mainButtonWidgets.addAll([
      Flexible(
        child: Text(
          widget.button.label,
          style: textStyle?.copyWith(color: colorBase),
        ),
      ),
    ]);
    if (widget.children != null) {
      mainButtonWidgets.addAll([
        SizedBox(width: gap),
        Icon(Icons.arrow_drop_down, color: colorBase),
      ]);
    }
    Widget mainButton = TextButton(
      onPressed: _activate,
      child: Padding(
        padding: density.all(8, min: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: mainButtonWidgets),
      ),
    );
    if (widget.children == null) return _withSemantics(mainButton);
    return _withSemantics(
      PopupMenuButton<String>(
        offset: const Offset(0, 40),
        key: popupButtonKey,
        initialValue: '/',
        onSelected: (value) {
          if (value.startsWith('/')) {
            final ButtonOptions? option = menuOptions[value];
            if (!widget.pop && (option?.back ?? false)) {
              Utils.popOrPushNamed(context: context, path: value);
            } else if (widget.pop) {
              Navigator.popAndPushNamed(context, value);
            } else {
              Navigator.pushNamed(context, value);
            }
          }
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onHover: (event) {
            dynamic state = popupButtonKey.currentState;
            state.showButtonMenu();
          },
          child: mainButton,
        ),
        itemBuilder: (BuildContext context) => buttons,
      ),
    );
  }

  /// Runs the primary button action.
  ///
  /// Invokes [ButtonOptions.onTap] and then navigates to [ButtonOptions.path],
  /// replacing the current route when [SmartButton.pop] is `true`. When
  /// [ButtonOptions.back] is set the current route is popped instead, so the
  /// browser and system back button return to the previous screen; the path is
  /// opened only when there is no history to return to. This is the single
  /// activation path shared by the rendered button and by autonomous agents
  /// driving the widget through its `automationKey`.
  void _activate() {
    widget.button.onTap?.call();
    final path = widget.button.path;
    if (path == null) return;
    if (widget.pop) {
      Navigator.popAndPushNamed(context, path);
    } else if (widget.button.back) {
      Utils.popOrPushNamed(context: context, path: path);
    } else {
      Navigator.pushNamed(context, path);
    }
  }

  /// Wraps [child] in a [Semantics] container with label, identifier, and enabled state.
  ///
  /// Uses [SmartButton.semanticsLabel] when provided; falls back to
  /// [ButtonOptions.label] from [widget.button]. The [enabled] flag reflects
  /// whether the button has an actionable [ButtonOptions.path] or
  /// [ButtonOptions.onTap]. The result is also published to the live agent
  /// element index when [SmartButton.automationKey] is set, which adds no
  /// semantics node of its own and leaves the accessibility tree unchanged.
  Widget _withSemantics(Widget child) {
    final bool isActionable =
        widget.button.path != null || widget.button.onTap != null;
    return AgentElement(
      id: widget.automationKey,
      type: AgentElementType.button,
      label: widget.semanticsLabel ?? widget.button.label,
      hint: widget.semanticHint,
      enabledGetter: () => isActionable,
      activator: isActionable ? _activate : null,
      child: Semantics(
        label: widget.semanticsLabel ?? widget.button.label,
        hint: widget.semanticHint,
        enabled: isActionable,
        child: child,
      ),
    );
  }
}
