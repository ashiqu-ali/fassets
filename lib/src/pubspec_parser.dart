import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

class PubspecParser {
  final String projectRoot;

  PubspecParser(this.projectRoot);

  /// Reads the target project's pubspec.yaml and returns declared asset
  /// folder paths (entries ending with `/`), normalized.
  List<String> getAssetPaths() {
    final file = File(p.join(projectRoot, 'pubspec.yaml'));
    if (!file.existsSync()) {
      throw FileSystemException('pubspec.yaml not found', projectRoot);
    }

    final content = file.readAsStringSync();
    final doc = loadYaml(content);
    if (doc is! YamlMap) return [];

    final flutter = doc['flutter'];
    if (flutter is! YamlMap) return [];

    final assets = flutter['assets'];
    if (assets is! YamlList) return [];

    return assets
        .cast<String>()
        .where((entry) => entry.endsWith('/'))
        .map((entry) => p.normalize(entry))
        .toList();
  }

  /// Returns `true` if [folderPath] exactly matches or is a subdirectory
  /// of a declared asset path.
  bool isPathDeclared(String folderPath) {
    final paths = getAssetPaths();
    final normalized = p.normalize(folderPath);
    return paths.any(
      (declared) => normalized == declared || p.isWithin(declared, normalized),
    );
  }
}
