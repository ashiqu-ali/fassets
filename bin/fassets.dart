import 'dart:io';

import 'package:args/args.dart';
import 'package:fassets/fassets.dart';

const String version = '0.0.1';

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Print usage information.',
    )
    ..addFlag('version', negatable: false, help: 'Print the tool version.')
    ..addFlag(
      'verbose',
      abbr: 'v',
      negatable: false,
      help: 'Show detailed output.',
    )
    ..addOption(
      'folder',
      abbr: 'f',
      help:
          'Process only this asset folder.\n'
          'Must be a full path from project root (e.g. assets/icons/home).',
    )
    ..addOption(
      'output',
      abbr: 'o',
      help: 'Output directory for generated files.',
      defaultsTo: 'lib/src/core/domain/constants/assets',
    );

  try {
    final results = parser.parse(arguments);

    if (results.flag('help')) {
      _printUsage(parser);
      return;
    }

    if (results.flag('version')) {
      print('fassets $version');
      return;
    }

    final generator = AssetGenerator(
      projectRoot: Directory.current.path,
      outputDir: results.option('output')!,
      folderFilter: results.option('folder'),
      verbose: results.flag('verbose'),
    );

    generator.run();
  } on FormatException catch (e) {
    stderr.writeln('Error: ${e.message}');
    stderr.writeln('');
    _printUsage(parser);
    exitCode = 2;
  }
}

void _printUsage(ArgParser parser) {
  stdout.writeln(
    'fassets — Generate type-safe Dart constants from Flutter asset directories.',
  );
  stdout.writeln('');
  stdout.writeln('Usage: fassets [options]');
  stdout.writeln('');
  stdout.writeln(parser.usage);
  stdout.writeln('');
  stdout.writeln('Examples:');
  stdout.writeln(
    '  fassets                          Generate for all declared asset paths',
  );
  stdout.writeln(
    '  fassets -f assets/icons/home     Generate for a specific folder only',
  );
  stdout.writeln('  fassets -o lib/constants/assets  Custom output directory');
  stdout.writeln('  fassets -v                       Verbose output');
}
