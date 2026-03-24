import 'name_utils.dart';

class Merger {
  /// Merges new asset constants into an existing generated file.
  ///
  /// Returns the updated content when new constants were appended,
  /// or `null` if nothing changed.
  String? merge(String existingContent, List<String> fileNames) {
    // Collect every constant already present (except baseUrl).
    final existingConsts = RegExp(r'static const String (\w+) = ')
        .allMatches(existingContent)
        .map((m) => m.group(1)!)
        .where((name) => name != 'baseUrl')
        .toSet();

    // Keep only files whose const name is not yet in the class.
    final newFiles = fileNames
        .where((f) => !existingConsts.contains(fileNameToConstName(f)))
        .toList();

    if (newFiles.isEmpty) return null;

    // Locate the closing brace of the class.
    final closingIndex = existingContent.lastIndexOf('}');
    if (closingIndex == -1) return null;

    final newLines = StringBuffer();
    for (final fileName in newFiles) {
      final constName = fileNameToConstName(fileName);
      newLines.writeln(
        "  static const String $constName = '\$baseUrl/$fileName';",
      );
    }

    final before = existingContent.substring(0, closingIndex);
    final after = existingContent.substring(closingIndex);
    return '$before$newLines$after';
  }
}
