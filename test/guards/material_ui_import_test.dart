import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The SDK Material and Cupertino libraries, which Flutter 3.50 moved out of
/// the SDK into the `material_ui` and `cupertino_ui` forks this package depends
/// on.
///
/// Both still exist and still compile, so importing one is not a build error —
/// which is exactly what makes the mistake easy to ship. What it breaks is the
/// runtime assertion: the SDK widgets assert an *exact-type* ancestor lookup
/// (`debugCheckHasMaterial` and friends) for a type that `material_ui`
/// redeclares, so an SDK widget built inside a `material_ui` tree finds no
/// matching ancestor and throws `No Material widget found`.
const List<String> sdkMaterialLibraries = <String>['material', 'cupertino'];

/// Matches an `import`/`export` of an SDK material or cupertino library.
final RegExp sdkMaterialImport = RegExp(
  """^\\s*(?:import|export)\\s+['"]package:flutter/(material|cupertino)\\.dart['"]""",
  multiLine: true,
);

/// Returns the SDK material libraries imported or exported by [source].
List<String> findSdkMaterialImports(String source) => sdkMaterialImport
    .allMatches(source)
    .map((match) => match.group(1)!)
    .toList(growable: false);

/// Matches a `pubspec.yaml` dependency entry for [package].
RegExp dependencyDeclaration(String package) =>
    RegExp('^\\s{2}$package:', multiLine: true);

/// Returns the repository-relative path of every Dart file under [root].
List<String> dartFilesUnder(String root) =>
    Directory(root)
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => file.path)
        .where((path) => path.endsWith('.dart') && !path.endsWith('.g.dart'))
        .toList(growable: false);

void main() {
  group('material_ui import guard', () {
    group('findSdkMaterialImports', () {
      test('should flag an SDK material import', () {
        // Arrange
        const source = "import 'package:flutter/material.dart';\n";

        // Act
        final imports = findSdkMaterialImports(source);

        // Assert
        expect(imports, ['material']);
      });

      test('should flag an SDK cupertino export', () {
        // Arrange
        const source = "export 'package:flutter/cupertino.dart';\n";

        // Act
        final imports = findSdkMaterialImports(source);

        // Assert
        expect(imports, ['cupertino']);
      });

      test('should ignore the material_ui and cupertino_ui forks', () {
        // Arrange
        const source =
            "import 'package:material_ui/material_ui.dart';\n"
            "import 'package:cupertino_ui/cupertino_ui.dart';\n";

        // Act
        final imports = findSdkMaterialImports(source);

        // Assert
        expect(imports, isEmpty);
      });

      test('should ignore a comment that mentions the SDK library', () {
        // Arrange
        const source = "// was: import 'package:flutter/material.dart';\n";

        // Act
        final imports = findSdkMaterialImports(source);

        // Assert
        expect(imports, isEmpty);
      });
    });

    group('dependencyDeclaration', () {
      test('should match a top-level dependency entry', () {
        // Arrange
        const pubspec = 'dependencies:\n  image_network: ^2.6.0\n';

        // Act & Assert
        expect(
          dependencyDeclaration('image_network').hasMatch(pubspec),
          isTrue,
        );
      });

      test('should not match a commented-out entry', () {
        // Arrange
        const pubspec = 'dependencies:\n  # image_network: ^2.6.0\n';

        // Act & Assert
        expect(
          dependencyDeclaration('image_network').hasMatch(pubspec),
          isFalse,
        );
      });
    });

    test('should not import an SDK material library from lib', () {
      // Arrange
      final violations = <String>[];
      for (final path in dartFilesUnder('lib')) {
        final source = File(path).readAsStringSync();
        for (final library in findSdkMaterialImports(source)) {
          violations.add('$path imports package:flutter/$library.dart');
        }
      }

      // Act & Assert
      expect(
        violations,
        isEmpty,
        reason:
            'Import package:material_ui/material_ui.dart instead. Flutter 3.50 '
            'moved Material and Cupertino out of the SDK; the SDK widgets '
            'assert an exact-type ancestor lookup for types material_ui '
            'redeclares, so mixing the two raises "No Material widget found" '
            'at runtime:\n${violations.join('\n')}',
      );
    });

    test('should not depend on image_network', () {
      // Arrange
      final pubspec = File('pubspec.yaml').readAsStringSync();

      // Act
      final declared = dependencyDeclaration('image_network').hasMatch(pubspec);

      // Assert
      expect(
        declared,
        isFalse,
        reason:
            'image_network 2.6.0 imports package:flutter/material.dart and '
            'builds an unconditional InkWell, which asserts on the SDK '
            'Material type and throws "No Material widget found" under a '
            'material_ui MaterialApp. Use Image.network from material_ui '
            'instead (see lib/component/smart_image.dart).',
      );
    });

    test('should keep the web image path rendering through Image.network', () {
      // Arrange
      final source = File('lib/component/smart_image.dart').readAsStringSync();

      // Act & Assert
      // The dependency was removed to fix the assertion, so assert what
      // replaced it: a naive "image_network is gone" check also passes if the
      // web branch renders nothing at all.
      expect(
        source,
        contains('Image.network'),
        reason: 'SmartImage must still render network images on web.',
      );
      expect(
        source,
        contains('webHtmlElementStrategy: WebHtmlElementStrategy.fallback'),
        reason:
            'The web path needs the <img> fallback for cross-origin images '
            'that the decode path cannot fetch. It is only honoured when no '
            'headers are passed, so the web call site must not set headers.',
      );
      expect(
        source,
        contains('IgnorePointer'),
        reason:
            'RenderImage absorbs hit tests, so a bare Image.network on web '
            'swallows taps meant for a tappable card behind it. The web image '
            'must stay pointer-transparent.',
      );
    });
  });
}
