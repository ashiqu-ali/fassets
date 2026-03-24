/// Converts a file name to a camelCase constant name.
///
///   'house.svg'       → 'house'
///   'house_dark.svg'  → 'houseDark'
///   'delete_icon.svg' → 'deleteIcon'
///   'my-file.png'     → 'myFile'
String fileNameToConstName(String fileName) {
  final dotIndex = fileName.lastIndexOf('.');
  final baseName = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;

  final parts = baseName
      .split(RegExp(r'[^a-zA-Z0-9]+'))
      .where((p) => p.isNotEmpty)
      .toList();

  if (parts.isEmpty) return 'unnamed';

  final buffer = StringBuffer(parts.first.toLowerCase());
  for (var i = 1; i < parts.length; i++) {
    final part = parts[i];
    buffer.write(part[0].toUpperCase());
    if (part.length > 1) buffer.write(part.substring(1).toLowerCase());
  }

  var result = buffer.toString();

  // Dart identifiers cannot start with a digit
  if (RegExp(r'^[0-9]').hasMatch(result)) {
    result = '\$$result';
  }

  return result;
}

/// Converts a folder path to a PascalCase class name.
///
/// The first segment (root asset folder) is always stripped,
/// so it works regardless of whether the folder is named
/// `assets/`, `asset/`, `images/`, etc.
///
/// Pattern: App + [subfolders deepest-first] + category
///
///   'assets/icons'           → 'AppIcons'
///   'assets/png'             → 'AppPng'
///   'assets/icons/home'      → 'AppHomeIcons'
///   'assets/icons/home/dark' → 'AppDarkHomeIcons'
///   'images/icons'           → 'AppIcons'
///   'asset/icons'            → 'AppIcons'
///   'images/'                → 'AppImages'
String folderPathToClassName(String folderPath) {
  var path = folderPath.replaceAll('\\', '/');
  if (path.endsWith('/')) path = path.substring(0, path.length - 1);

  final segments = path.split('/')..removeWhere((s) => s.isEmpty);

  // Remove the first segment (root asset folder like assets/, images/, etc.)
  if (segments.length > 1) {
    segments.removeAt(0);
  }

  if (segments.isEmpty) return 'AppAssets';

  final category = segments.first;
  final subfolders = segments.sublist(1);

  final buffer = StringBuffer('App');
  for (final folder in subfolders.reversed) {
    buffer.write(_toPascalCase(folder));
  }
  buffer.write(_toPascalCase(category));

  return buffer.toString();
}

/// Converts a PascalCase class name to a snake_case file name (without extension).
///
///   'AppIcons'         → 'app_icons'
///   'AppHomeIcons'     → 'app_home_icons'
///   'AppDarkHomeIcons' → 'app_dark_home_icons'
String classNameToFileName(String className) {
  return className
      .replaceAllMapped(
        RegExp(r'(?<=[a-z0-9])([A-Z])'),
        (match) => '_${match.group(1)}',
      )
      .toLowerCase();
}

String _toPascalCase(String input) {
  final parts = input.split(RegExp(r'[_\-\s]+'));
  return parts.map((p) {
    if (p.isEmpty) return '';
    return p[0].toUpperCase() + p.substring(1).toLowerCase();
  }).join();
}
