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

/// The only files permitted to import an SDK material library, and why.
///
/// Keyed by exact repository-relative path so the exception cannot widen: a new
/// import anywhere else still fails, and renaming the file drops the exception.
/// Each entry isolates the import rather than letting it spread through the
/// codebase.
const Map<String, String> sdkMaterialImportAllowList = <String, String>{
  'lib/component/legacy_material_scope.dart':
      'Deliberately supplies an SDK `Material` ancestor so that '
      'image_network — a dependency that has not migrated to material_ui and '
      'builds an unconditional InkWell — can render on web. Its own '
      'android/ios and web rendering are the only paths that load '
      'cross-origin images from this host, whose response carries no '
      'access-control-allow-origin header. See the comment in that file.',
};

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

      test('should flag a prefixed SDK material import', () {
        // Arrange
        const source =
            "import 'package:flutter/material.dart' as sdk;\n"
            "import 'package:flutter/material.dart' show Material;\n";

        // Act
        final imports = findSdkMaterialImports(source);

        // Assert
        expect(imports, ['material', 'material']);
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

    test('should only allow an SDK material import in the allow-listed file', () {
      // Arrange
      final violations = <String>[];
      for (final path in dartFilesUnder('lib')) {
        final normalized = path.replaceAll(r'\', '/');
        if (sdkMaterialImportAllowList.containsKey(normalized)) continue;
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
            'at runtime. The only sanctioned exception is '
            'lib/component/legacy_material_scope.dart:\n'
            '${violations.join('\n')}',
      );
    });

    test('should have no dead entries in the SDK material allow-list', () {
      // Arrange
      final existing = dartFilesUnder('lib')
          .map((path) => path.replaceAll(r'\', '/'))
          .toSet();

      // Act
      final dead = sdkMaterialImportAllowList.keys
          .where((path) => !existing.contains(path))
          .toList();

      // Assert
      expect(
        dead,
        isEmpty,
        reason:
            'Every allow-list entry must name a file that exists, so a '
            'renamed or deleted exception is deleted rather than left behind '
            'silently permitting the path it used to guard.',
      );
    });

    test('should keep the allow-listed exception minimal and justified', () {
      // Arrange
      final source = File('lib/component/legacy_material_scope.dart')
          .readAsStringSync();

      // Act
      final imports = findSdkMaterialImports(source);

      // Assert
      expect(
        imports,
        ['material'],
        reason:
            'The exception must import exactly one SDK library. Importing '
            '`cupertino` as well, or a second material import, means the '
            'exception is growing.',
      );
      expect(
        source,
        contains('show Material'),
        reason:
            'Narrow the import with `show` so the legacy library cannot leak '
            'into the file unnoticed.',
      );
      expect(
        sdkMaterialImportAllowList['lib/component/legacy_material_scope.dart'],
        isNotNull,
        reason: 'The exception must carry a written justification.',
      );
    });

    test('should keep image_network for cross-origin web image loading', () {
      // Arrange
      final pubspec = File('pubspec.yaml').readAsStringSync();

      // Act
      final declared = dependencyDeclaration('image_network').hasMatch(pubspec);

      // Assert
      expect(
        declared,
        isTrue,
        reason:
            'The media host this package loads from sends no '
            'access-control-allow-origin header, so Image.network\'s '
            'CanvasKit decode path (an XHR) is blocked on web. image_network '
            'renders through a real HTML <img>, which is not subject to CORS '
            'read restrictions. Removing it breaks cross-origin web images.',
      );
    });

    test('should keep the web image path rendering through ImageNetwork', () {
      // Arrange
      final source = File('lib/component/smart_image.dart').readAsStringSync();

      // Act & Assert
      expect(
        source,
        contains('ImageNetwork('),
        reason:
            'SmartImage must render web images through ImageNetwork, which '
            'uses an HTML <img> and therefore works cross-origin.',
      );
      expect(
        source,
        contains('LegacyMaterialScope('),
        reason:
            'ImageNetwork builds an unconditional InkWell, which asserts on an '
            'SDK `Material` ancestor that a material_ui tree does not provide. '
            'Without this wrapper it throws "No Material widget found" on web.',
      );
      expect(
        source,
        contains('IgnorePointer'),
        reason:
            'ImageNetwork\'s overlay InkWell uses HitTestBehavior.opaque, so a '
            'bare ImageNetwork swallows taps meant for a tappable card behind '
            'it. The web image must stay pointer-transparent.',
      );
      expect(
        source,
        isNot(contains('webHtmlElementStrategy:')),
        reason:
            'The <img> strategy was a workaround for the missing dependency. '
            'With ImageNetwork restored it is dead code, and leaving it would '
            'imply two competing web rendering paths.',
      );
    });
  });
}
