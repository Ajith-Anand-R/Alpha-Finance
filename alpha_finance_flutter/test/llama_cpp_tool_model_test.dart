import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/services/llama_cpp_tool_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('extractFirstJsonObject isolates valid balanced JSON from model output', () {
    const raw = 'Sure! {"action":"calculate_spending","category":"food","period":"current_month"} done.';
    expect(
      LlamaCppToolModel.extractFirstJsonObject(raw),
      '{"action":"calculate_spending","category":"food","period":"current_month"}',
    );
    expect(
      LlamaCppToolModel.extractFirstJsonObject('{"note":"brace } inside string","action":"list_goals"} extra'),
      '{"note":"brace } inside string","action":"list_goals"}',
    );
    expect(LlamaCppToolModel.extractFirstJsonObject('no json here'), isNull);
  });

  test('validateGgufHeader accepts GGUF magic bytes and rejects invalid files', () async {
    final dir = await Directory.systemTemp.createTemp('af-gguf-test-');
    try {
      final good = File('${dir.path}/model.gguf');
      await good.writeAsBytes([0x47, 0x47, 0x55, 0x46, ...List.filled(64, 0)]);
      await LocalModelStore.validateGgufHeader(good.path);

      final bad = File('${dir.path}/fake.gguf');
      await bad.writeAsBytes(List.filled(64, 0x41));
      await expectLater(
        LocalModelStore.validateGgufHeader(bad.path),
        throwsFormatException,
      );
    } finally {
      await dir.delete(recursive: true);
    }
  });

  test('LlamaCppToolModel refreshes status, proposes JSON, and unloads cleanly', () async {
    const ch = MethodChannel('test.alpha.llama');
    var loaded = false;
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'status':
          return {
            'nativeAvailable': true,
            'loaded': loaded,
            'runtime': 'llama.cpp',
            'modelId': loaded ? 'functiongemma-270m-q4.gguf' : null,
            'contextTokens': loaded ? 1024 : 0,
          };
        case 'load':
          loaded = true;
          return {'loaded': true};
        case 'propose':
          return '```json\n{"action":"list_budgets"}\n```';
        case 'unload':
          loaded = false;
          return {'loaded': false};
      }
      return null;
    });
    final dir = await Directory.systemTemp.createTemp('af-gguf-call-');
    try {
      final modelFile = File('${dir.path}/fg.gguf');
      await modelFile.writeAsBytes([0x47, 0x47, 0x55, 0x46, ...List.filled(64, 0)]);
      final model = LlamaCppToolModel(channel: ch);
      expect((await model.refreshStatus()).loaded, false);
      expect(await model.proposeCommand('my budgets', '{}'), isNull);

      final st = await model.loadModel(LocalGgufModelRecord(
        filePath: modelFile.path,
        displayName: 'functiongemma-270m-q4.gguf',
        sizeBytes: 68,
        sha256Digest: 'abc',
      ));
      expect(st.loaded, true);
      expect(await model.proposeCommand('my budgets', '{}'), '{"action":"list_budgets"}');
      expect((await model.unloadModel()).loaded, false);
      expect(calls, ['status', 'load', 'status', 'propose', 'unload', 'status']);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ch, null);
      await dir.delete(recursive: true);
    }
  });
}
