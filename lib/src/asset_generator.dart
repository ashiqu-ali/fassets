import 'dart:io';

import 'package:path/path.dart' as p;

import 'barrel_generator.dart';
import 'code_generator.dart';
import 'directory_scanner.dart';
import 'logger.dart';
import 'merger.dart';
import 'name_utils.dart';
import 'pubspec_parser.dart';

class AssetGenerator {
  final String projectRoot;
  final String outputDir;
  final String? folderFilter;
  final Logger logger;

  AssetGenerator({
    required this.projectRoot,
    required this.outputDir,
    this.folderFilter,
    bool verbose = false,
  }) : logger = Logger(verbose: verbose);

  void run() {
    stdout.writeln('fassets — Flutter Asset Generator\n');

    // ── 1. Parse pubspec.yaml ──────────────────────────────────────────
    final parser = PubspecParser(projectRoot);
    final List<String> assetPaths;

    try {
      assetPaths = parser.getAssetPaths();
    } on FileSystemException catch (e) {
      logger.error(e.message);
      return;
    }

    if (assetPaths.isEmpty) {
      logger.warn(
        'No asset folder paths found in pubspec.yaml '
        '(flutter → assets section).',
      );
      return;
    }

    logger.debug('Declared asset paths: $assetPaths');

    // ── 2. Resolve paths to process ────────────────────────────────────
    final List<String> pathsToProcess;

    if (folderFilter != null) {
      final normalized = p.normalize(folderFilter!);
      if (!parser.isPathDeclared(normalized)) {
        logger.warn(
          '"$normalized" is not covered by any asset path in pubspec.yaml. '
          'Skipping.',
        );
        return;
      }
      pathsToProcess = [normalized];
    } else {
      pathsToProcess = assetPaths;
    }

    // ── 3. Scan & generate ─────────────────────────────────────────────
    final scanner = DirectoryScanner();
    final codeGen = CodeGenerator();
    final merger = Merger();
    final generatedFileNames = <String>[];

    var created = 0;
    var updated = 0;
    var skipped = 0;

    for (final assetPath in pathsToProcess) {
      final fullPath = p.join(projectRoot, assetPath);

      if (!Directory(fullPath).existsSync()) {
        logger.warn('Directory "$assetPath" not found on disk. Skipping.');
        continue;
      }

      final dirMap = scanner.scan(fullPath);

      if (dirMap.isEmpty) {
        logger.warn('Directory "$assetPath" is empty. Skipping.');
        continue;
      }

      for (final entry in dirMap.entries) {
        final dirFullPath = entry.key;
        final files = entry.value;

        // Convert absolute scan path back to a project-relative path.
        final relativePath = p.relative(dirFullPath, from: projectRoot);
        final className = folderPathToClassName(relativePath);
        final dartFileName = '${classNameToFileName(className)}.dart';
        final outputPath = p.join(projectRoot, outputDir, dartFileName);

        generatedFileNames.add(dartFileName);

        final outputFile = File(outputPath);

        if (outputFile.existsSync()) {
          final existing = outputFile.readAsStringSync();
          final merged = merger.merge(existing, files);

          if (merged != null) {
            outputFile.writeAsStringSync(merged);
            final newCount = _countNewConstants(existing, files);
            logger.info('Updated $dartFileName (+$newCount constants)');
            updated++;
          } else {
            logger.debug('No changes needed for $dartFileName');
            skipped++;
          }
        } else {
          // Ensure the output directory exists.
          Directory(p.join(projectRoot, outputDir)).createSync(recursive: true);

          final content = codeGen.generate(
            className: className,
            baseUrl: relativePath,
            fileNames: files,
          );
          outputFile.writeAsStringSync(content);
          logger.info('Created $dartFileName (${files.length} constants)');
          created++;
        }
      }
    }

    // ── 4. Update barrel file ──────────────────────────────────────────
    if (generatedFileNames.isNotEmpty) {
      BarrelGenerator().update(
        p.join(projectRoot, outputDir),
        generatedFileNames,
      );
      logger.info('Updated index.dart');
    }

    // ── 5. Summary ─────────────────────────────────────────────────────
    stdout.writeln(
      '\nDone! Created: $created | Updated: $updated | Unchanged: $skipped',
    );
  }

  /// Counts how many files from [files] are not yet present in [existing].
  int _countNewConstants(String existing, List<String> files) {
    final existingConsts = RegExp(r'static const String (\w+) = ')
        .allMatches(existing)
        .map((m) => m.group(1)!)
        .where((n) => n != 'baseUrl')
        .toSet();

    return files
        .where((f) => !existingConsts.contains(fileNameToConstName(f)))
        .length;
  }
}
