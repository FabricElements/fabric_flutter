// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';

/// The single sanctioned exception to the package's ban on SDK Material
/// imports, isolated here so the intent is explicit and auditable.
///
/// Flutter 3.50 moved `Material` and `Cupertino` out of the SDK into the
/// [material_ui](https://pub.dev/packages/material_ui) fork. Both libraries
/// still exist, and each declares its *own* `Material` type — they are not
/// interchangeable, because the SDK widgets look their ancestor up by exact
/// type identity.
///
/// A package that still lives on the SDK side (here, `image_network`, which
/// builds an unconditional `InkWell`) therefore cannot be satisfied by a
/// `material_ui` `Material` ancestor: `debugCheckHasMaterial` finds no matching
/// ancestor and raises `No Material widget found`. Wrapping such a subtree in
/// this widget supplies the SDK-type ancestor it is actually looking for.
///
/// Do not use this to build new UI. Prefer `material_ui` directly; reach for
/// this only when a dependency genuinely cannot be migrated.
class LegacyMaterialScope extends StatelessWidget {
  /// Creates an SDK `Material` scope for a subtree that still requires one.
  const LegacyMaterialScope({required this.child, super.key});

  /// The subtree that needs an SDK `Material` ancestor.
  final Widget child;

  /// Rebuilds when [child] changes.
  @override
  Widget build(BuildContext context) {
    return Material(type: MaterialType.transparency, child: child);
  }
}
