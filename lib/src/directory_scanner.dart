import 'dart:io';

import 'package:path/path.dart' as p;

class DirectoryScanner {
  /// Hidden / OS-generated files to ignore.
  static const _ignored = {'.DS_Store', 'Thumbs.db', '.gitkeep'};

  /// Recursively scans [dirPath] and returns a map of
  /// normalised directory path → sorted list of file names.
  ///
  /// Only directories that contain at least one file are included.
  Map<String, List<String>> scan(String dirPath) {
    final dir = Directory(p.normalize(dirPath));
    if (!dir.existsSync()) return {};

    final result = <String, List<String>>{};
    _scanRecursive(dir, result);
    return result;
  }

  void _scanRecursive(Directory dir, Map<String, List<String>> result) {
    final List<FileSystemEntity> entities;
    try {
      entities = dir.listSync();
    } on FileSystemException {
      return; // skip inaccessible directories
    }

    final files = <String>[];

    for (final entity in entities) {
      final name = p.basename(entity.path);
      if (name.startsWith('.') || _ignored.contains(name)) continue;

      if (entity is File) {
        files.add(name);
      } else if (entity is Directory) {
        _scanRecursive(entity, result);
      }
    }

    if (files.isNotEmpty) {
      files.sort();
      result[p.normalize(dir.path)] = files;
    }
  }
}
