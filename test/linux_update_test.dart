@TestOn('linux')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:binfae_desktop/services/updater_service.dart';

Future<void> _write(String path, String content) async {
  final f = File(path);
  await f.parent.create(recursive: true);
  await f.writeAsString(content);
}

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('binfae_update_test');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  /// Monta um .tar.gz com o mesmo formato publicado na release.
  Future<File> buildPackage(String version, {bool withExe = true}) async {
    final src = Directory('${root.path}/pkg_$version/binfae-desktop');
    if (withExe) await _write('${src.path}/binfae_desktop', 'exe $version');
    await _write('${src.path}/data/version.txt', version);
    final archive = File('${root.path}/BinfaeDesktop-Linux-$version.tar.gz');
    final r = await Process.run('tar', ['-czf', archive.path, '-C', src.parent.path, 'binfae-desktop']);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    return archive;
  }

  test('substitui a pasta instalada pela nova versão e guarda a anterior em .old', () async {
    final appDir = '${root.path}/share/binfae-desktop';
    await _write('$appDir/binfae_desktop', 'exe old');
    await _write('$appDir/data/version.txt', 'old');
    await _write('$appDir/data/removido.txt', 'arquivo que não existe na versão nova');

    final archive = await buildPackage('new');
    final exe = await UpdaterService.replaceLinuxInstall(archive, executablePath: '$appDir/binfae_desktop');

    expect(exe, '$appDir/binfae_desktop');
    expect(await File(exe).readAsString(), 'exe new');
    expect(await File('$appDir/data/version.txt').readAsString(), 'new');
    expect(await File('$appDir/data/removido.txt').exists(), isFalse);
    expect(await File('$appDir.old/data/version.txt').readAsString(), 'old');
    expect(await archive.exists(), isFalse);
    // Nenhuma pasta temporária de atualização deve sobrar.
    final leftovers = Directory('${root.path}/share').listSync().map((e) => e.uri.pathSegments.where((s) => s.isNotEmpty).last);
    expect(leftovers.toSet(), {'binfae-desktop', 'binfae-desktop.old'});
  });

  test('pacote sem executável não altera a instalação atual', () async {
    final appDir = '${root.path}/share/binfae-desktop';
    await _write('$appDir/binfae_desktop', 'exe old');

    final archive = await buildPackage('broken', withExe: false);
    await expectLater(
      UpdaterService.replaceLinuxInstall(archive, executablePath: '$appDir/binfae_desktop'),
      throwsA(isA<Exception>()),
    );
    expect(await File('$appDir/binfae_desktop').readAsString(), 'exe old');
    expect(await Directory('$appDir.old').exists(), isFalse);
  });
}
