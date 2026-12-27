import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../bin/add.dart';

void main() {
  final store = Directory.current;
  late Directory project;

  setUp(() {
    project = Directory.systemTemp.createTempSync('add_');
    File('${project.path}/pubspec.yaml').writeAsStringSync('name: app');
    Directory.current = project;
  });

  tearDown(() {
    Directory.current = store;
    project.deleteSync(recursive: true);
  });

  List<String> add(List<String> arguments) =>
      addDesign(parseRequest(arguments), store);

  Matcher problem(String text) => throwsA(
    isA<AddProblem>().having((p) => p.message, 'message', contains(text)),
  );

  test('it adds the design alone, whole', () {
    add(['slide_to_confirm']);
    expect(
      File('lib/slide_to_confirm/slide_to_confirm.dart').existsSync(),
      isTrue,
    );
    expect(Directory('lib/slide_to_confirm/src').listSync(), isNotEmpty);
    expect(Directory('lib').listSync(), hasLength(1));
  });

  test('it adds the page of the video when asked', () {
    add(['slide_to_confirm', '--example', '--to', 'lib/ui']);
    expect(File('lib/ui/slide_to_confirm_example.dart').existsSync(), isTrue);
  });

  test('it replaces nothing unless told to', () {
    add(['slide_to_confirm']);
    final entry = File('lib/slide_to_confirm/slide_to_confirm.dart')
      ..writeAsStringSync('mine');
    expect(() => add(['slide_to_confirm']), problem('already there'));
    expect(entry.readAsStringSync(), 'mine');
    final old = File('lib/slide_to_confirm/old.dart')..createSync();
    add(['slide_to_confirm', '--force']);
    expect(old.existsSync(), isFalse);
    expect(entry.readAsStringSync(), isNot('mine'));
  });

  test('it says what is wrong', () {
    expect(() => add([]), problem('Name one design'));
    expect(() => add(['a', 'b']), problem('Name one design'));
    expect(() => add(['../../etc']), problem('not the name'));
    expect(() => add(['nothing_here']), problem('no design called'));
    expect(() => add(['a', '--what']), problem('Unknown option'));
    expect(() => add(['a', '--to']), problem('needs a folder'));
    File('pubspec.yaml').deleteSync();
    expect(() => add(['slide_to_confirm']), problem('no pubspec.yaml'));
  });
}
