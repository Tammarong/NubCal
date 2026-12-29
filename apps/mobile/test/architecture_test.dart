import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps dependencies pointing inward: ui → domain ← data, joined in di.
void main() {
  final forbidden = <String, List<Pattern>>{
    'lib/domain': ['package:flutter', '/data/', '/ui/', '/di/', '/app/'],
    'lib/data': ['package:flutter_riverpod', '/ui/', '/di/', '/app/'],
    'lib/ui': ['/data/', 'package:sqflite', 'package:http', '/app/'],
  };
  for (final MapEntry(key: folder, value: patterns) in forbidden.entries) {
    test('$folder keeps to its layer', () {
      for (final file in _dartFiles(folder)) {
        for (final line in _imports(file)) {
          for (final pattern in patterns) {
            expect(line, isNot(contains(pattern)), reason: file.path);
          }
        }
      }
    });
  }

  test('ViewModels do not depend on widgets', () {
    final files = _dartFiles(
      'lib/ui',
    ).where((file) => file.uri.path.contains('/view_models/')).toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      for (final line in _imports(file)) {
        expect(line, isNot(contains('package:flutter/')), reason: file.path);
        expect(line, isNot(contains('/views/')), reason: file.path);
      }
    }
  });
}

Iterable<File> _dartFiles(String folder) => Directory(folder)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'));

Iterable<String> _imports(File file) =>
    file.readAsLinesSync().where((line) => line.startsWith('import '));
