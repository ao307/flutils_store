import 'dart:io';

/// Where the designs are.
const _repository = 'https://github.com/ao307/flutils_store.git';

const _usage = '''
Adds a design to your Flutter project. Run it in the project's folder.

  dart pub global run flutils_store:add <design> [options]

  --example      Also add the page of the video, as lib/<design>_example.dart
  --to <folder>  Where to put it (default: lib)
  --force        Replace the one already there, with your changes in it
''';

/// What went wrong, in words for whoever runs the command.
class AddProblem implements Exception {
  /// Creates a problem.
  const AddProblem(this.message);

  /// What to tell them.
  final String message;
}

/// What was asked for.
typedef AddRequest = ({
  String design,
  String to,
  bool example,
  bool force,
  String? from,
});

/// Copies one design out of the repository into the project it runs in.
Future<void> main(List<String> arguments) async {
  if (arguments.isEmpty || arguments.contains('--help')) {
    stdout.write(_usage);
    return;
  }
  Directory? download;
  try {
    final request = parseRequest(arguments);
    final from = request.from;
    if (from == null) {
      download = await _download(request.design);
    }
    final added = addDesign(request, Directory(from ?? download!.path));
    stdout.writeln('Added:\n${added.map((path) => '  $path').join('\n')}');
  } on AddProblem catch (problem) {
    stderr.writeln(problem.message);
    exitCode = 1;
  } finally {
    download?.deleteSync(recursive: true);
  }
}

/// Reads the command line.
AddRequest parseRequest(List<String> arguments) {
  final names = <String>[];
  var to = 'lib';
  String? from;
  var example = false;
  var force = false;
  for (var i = 0; i < arguments.length; i++) {
    String value() {
      if (i + 1 >= arguments.length) {
        throw AddProblem('${arguments[i]} needs a folder.\n\n$_usage');
      }
      return arguments[++i];
    }

    switch (arguments[i]) {
      case '--example':
        example = true;
      case '--force':
        force = true;
      case '--to':
        to = value();
      // For trying it on a copy of the repository on this computer.
      case '--from':
        from = value();
      case final unknown when unknown.startsWith('-'):
        throw AddProblem('Unknown option $unknown.\n\n$_usage');
      case final name:
        names.add(name);
    }
  }
  if (names.length != 1) {
    throw const AddProblem('Name one design to add.\n\n$_usage');
  }
  // The name becomes a path, so nothing but a design's name gets through.
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(names.single)) {
    throw AddProblem('"${names.single}" is not the name of a design.');
  }
  return (
    design: names.single,
    to: to,
    example: example,
    force: force,
    from: from,
  );
}

/// Fetches only the folders of [design], always the latest.
Future<Directory> _download(String design) async {
  final folder = Directory.systemTemp.createTempSync('flutils_');
  Future<void> git(List<String> arguments) async {
    final ProcessResult result;
    try {
      result = await Process.run('git', arguments);
    } on ProcessException {
      throw const AddProblem('This needs git, which was not found.');
    }
    if (result.exitCode != 0) {
      throw AddProblem('Could not download it:\n${result.stderr}');
    }
  }

  try {
    await git([
      'clone',
      '--quiet',
      '--depth=1',
      '--filter=blob:none',
      '--sparse',
      _repository,
      folder.path,
    ]);
    await git([
      '-C',
      folder.path,
      'sparse-checkout',
      'set',
      '--no-cone',
      '/lib/*/$design/',
      '/lib/*/${design}_example.dart',
    ]);
  } on AddProblem {
    folder.deleteSync(recursive: true);
    rethrow;
  }
  return folder;
}

/// Copies what [request] asks for from [store], a copy of the repository.
/// Returns what was written.
List<String> addDesign(AddRequest request, Directory store) {
  if (!File('pubspec.yaml').existsSync()) {
    throw const AddProblem(
      'There is no pubspec.yaml here. Run this in the folder of your Flutter '
      'project.',
    );
  }
  final source = _find(store, request.design);
  if (source == null) {
    throw AddProblem(
      'There is no design called "${request.design}". They are listed at '
      'https://github.com/ao307/flutils_store',
    );
  }
  final target = Directory('${request.to}/${request.design}');
  final page = File('${source.path}_example.dart');
  final pageTarget = File('${target.path}_example.dart');
  final wantsPage = request.example && page.existsSync();

  // Everything is checked before anything is written.
  if (!request.force) {
    for (final entry in [target, if (wantsPage) pageTarget]) {
      if (entry.existsSync()) {
        throw AddProblem(
          '${entry.path} is already there. Add --force to replace it.',
        );
      }
    }
  }
  // A file the new version no longer has must not stay behind.
  if (target.existsSync()) target.deleteSync(recursive: true);
  _copy(source, target);
  if (wantsPage) page.copySync(pageTarget.path);
  return [target.path, if (wantsPage) pageTarget.path];
}

Directory? _find(Directory store, String design) {
  final lib = Directory('${store.path}/lib');
  if (!lib.existsSync()) return null;
  for (final section in lib.listSync().whereType<Directory>()) {
    final folder = Directory('${section.path}/$design');
    if (folder.existsSync()) return folder;
  }
  return null;
}

void _copy(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final entry in from.listSync()) {
    final name = entry.uri.pathSegments.lastWhere((part) => part.isNotEmpty);
    if (entry is Directory) {
      _copy(entry, Directory('${to.path}/$name'));
    } else if (entry is File) {
      entry.copySync('${to.path}/$name');
    }
  }
}
