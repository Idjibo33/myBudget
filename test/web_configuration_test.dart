import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Vérifie la configuration Web (Wasm, splash minimal, préconnexion CDN) et les
/// scripts de post-traitement du build (`patch_web_dev.py`, `versionner_build_web.py`).
void main() {
  test('web/index.html déclare le préconnect CDN, le splash minimal et son retrait', () {
    final String index = File('web/index.html').readAsStringSync();

    expect(
      index,
      contains('<link rel="preconnect" href="https://www.gstatic.com" crossorigin>'),
    );
    expect(index, contains('id="splash"'));
    expect(index, contains('<span class="splash__titre">MyBudget</span>'));
    expect(index, contains('flutter-first-frame'));
    expect(index, contains('prefers-color-scheme: dark'));
    expect(index, contains('prefers-reduced-motion: reduce'));
    expect(index, contains('<script src="flutter_bootstrap.js" async></script>'));
  });

  test('la CI active --wasm pour les builds Web (vérification, prod et dev)', () {
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();

    final int occurrencesWasm = RegExp(
      r'flutter build web --release --wasm',
    ).allMatches(workflow).length;

    expect(
      occurrencesWasm,
      3,
      reason: 'analyze-test-build + release-web prod + release-web dev',
    );
  });

  test('patch_web_dev.py et versionner_build_web.py gèrent un build Wasm', () {
    final Directory tmp = Directory.systemTemp.createTempSync('mybudget_web_wasm_');
    addTearDown(() => tmp.deleteSync(recursive: true));

    File('web/index.html').copySync('${tmp.path}/index.html');
    File('web/manifest.json').copySync('${tmp.path}/manifest.json');
    File('${tmp.path}/main.dart.js').writeAsStringSync('console.log("js");');
    File('${tmp.path}/main.dart.wasm').writeAsBytesSync(<int>[0, 97, 115, 109]);
    File('${tmp.path}/main.dart.mjs').writeAsStringSync('export default {};');
    File('${tmp.path}/flutter_bootstrap.js').writeAsStringSync(
      '_flutter.buildConfig={"builds":['
      '{"compileTarget":"dart2wasm","renderer":"skwasm",'
      '"mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},'
      '{"compileTarget":"dart2js","renderer":"canvaskit",'
      '"mainJsPath":"main.dart.js"}]}',
    );

    final ProcessResult patch = Process.runSync(
      'python3',
      <String>['scripts/patch_web_dev.py', tmp.path],
    );
    expect(patch.exitCode, 0, reason: '${patch.stderr}');

    final ProcessResult version = Process.runSync(
      'python3',
      <String>['scripts/versionner_build_web.py', tmp.path],
    );
    expect(version.exitCode, 0, reason: '${version.stderr}');

    final String index = File('${tmp.path}/index.html').readAsStringSync();
    final String bootstrap =
        File('${tmp.path}/flutter_bootstrap.js').readAsStringSync();

    expect(index, contains('<title>MyBudget Dev</title>'));
    expect(index, contains('<span class="splash__titre">MyBudget Dev</span>'));
    expect(index, contains('aria-label="Chargement de MyBudget Dev"'));
    expect(
      index,
      matches(RegExp(r'src="flutter_bootstrap\.js\?v=[0-9a-f]{16}"')),
    );
    expect(
      bootstrap,
      matches(RegExp(r'"mainJsPath":"main\.dart\.js\?v=[0-9a-f]{16}"')),
    );
    expect(
      bootstrap,
      matches(RegExp(r'"mainWasmPath":"main\.dart\.wasm\?v=[0-9a-f]{16}"')),
    );
    expect(
      bootstrap,
      matches(RegExp(r'"jsSupportRuntimePath":"main\.dart\.mjs\?v=[0-9a-f]{16}"')),
    );
  });

  test('versionner_build_web.py reste compatible avec un build JS seul et échoue si un binaire Wasm manque', () {
    final Directory tmpJs = Directory.systemTemp.createTempSync('mybudget_web_js_');
    addTearDown(() => tmpJs.deleteSync(recursive: true));

    File('web/index.html').copySync('${tmpJs.path}/index.html');
    File('${tmpJs.path}/main.dart.js').writeAsStringSync('console.log("js");');
    File('${tmpJs.path}/flutter_bootstrap.js').writeAsStringSync(
      '_flutter.buildConfig={"builds":[{"compileTarget":"dart2js",'
      '"renderer":"canvaskit","mainJsPath":"main.dart.js"}]}',
    );

    final ProcessResult okJs = Process.runSync(
      'python3',
      <String>['scripts/versionner_build_web.py', tmpJs.path],
    );
    expect(okJs.exitCode, 0, reason: '${okJs.stderr}');

    final Directory tmpManquant =
        Directory.systemTemp.createTempSync('mybudget_web_missing_');
    addTearDown(() => tmpManquant.deleteSync(recursive: true));

    File('web/index.html').copySync('${tmpManquant.path}/index.html');
    File('${tmpManquant.path}/main.dart.js').writeAsStringSync('console.log("js");');
    File('${tmpManquant.path}/flutter_bootstrap.js').writeAsStringSync(
      '_flutter.buildConfig={"builds":['
      '{"compileTarget":"dart2wasm","renderer":"skwasm",'
      '"mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},'
      '{"compileTarget":"dart2js","renderer":"canvaskit",'
      '"mainJsPath":"main.dart.js"}]}',
    );

    final ProcessResult echec = Process.runSync(
      'python3',
      <String>['scripts/versionner_build_web.py', tmpManquant.path],
    );
    expect(echec.exitCode, isNot(0));
  });
}
