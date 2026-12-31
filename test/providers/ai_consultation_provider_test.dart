import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myduit/providers/ai_consultation_provider.dart';
import 'package:myduit/services/ai_finance_tools.dart';
import 'package:myduit/services/gemini_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'test-key-1234567890-abcd';

class _FakeTools extends Fake implements AiFinanceTools {
  @override
  Future<Map<String, dynamic>> run(String name, Map<String, dynamic> args) async =>
      {'saldo': 1000};
}

http.Response _reply(List<Map<String, dynamic>> parts) => http.Response(
  jsonEncode({
    'candidates': [
      {
        'content': {'role': 'model', 'parts': parts},
      },
    ],
  }),
  200,
);

http.Response _text(String text) => _reply([
  {'text': text},
]);

http.Response _call() => _reply([
  {
    'functionCall': {'id': 'c1', 'name': 'posisi_keuangan', 'args': {}},
    'thoughtSignature': 'SIG',
  },
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Map<String, dynamic>> bodies;

  Future<AiConsultationProvider> provider(
    FutureOr<http.Response> Function(int call) respond, {
    bool ready = true,
  }) async {
    SharedPreferences.setMockInitialValues({'ai_data_consent_v1': ready});
    FlutterSecureStorage.setMockInitialValues(
      ready ? {'gemini_api_key': _key} : {},
    );
    bodies = [];
    final p = AiConsultationProvider(
      tools: _FakeTools(),
      now: () => DateTime(2026, 12, 31),
      gemini: GeminiService(
        retryDelay: Duration.zero,
        client: MockClient((r) async {
          bodies.add(
            r.body.isEmpty
                ? {}
                : jsonDecode(r.body) as Map<String, dynamic>,
          );
          return respond(bodies.length);
        }),
      ),
    );
    await p.load();
    return p;
  }

  test('runs the requested function and returns its result to the model', () async {
    final p = await provider((n) => n == 1 ? _call() : _text('Saldomu Rp 1.000'));
    await p.send('Berapa saldoku?');

    expect(p.messages.last.text, 'Saldomu Rp 1.000');
    expect(p.messages.last.dataRead, hasLength(1));
    final contents = bodies[1]['contents'] as List;
    expect(contents[1]['parts'][0]['thoughtSignature'], 'SIG');
    expect(contents[2]['parts'][0]['functionResponse'], {
      'id': 'c1',
      'name': 'posisi_keuangan',
      'response': {'saldo': 1000},
    });
  });

  test('stops a model that keeps calling functions', () async {
    final p = await provider((_) => _call());
    await p.send('Halo');
    expect(p.isSending, isFalse);
    expect(p.error, isNotNull);
    expect(bodies.last['toolConfig']['functionCallingConfig']['mode'], 'NONE');
  });

  test('a failed turn can be retried and leaves the history clean', () async {
    final p = await provider(
      (n) => switch (n) {
        1 => _text('satu'),
        2 => http.Response('', 429),
        _ => _text('dua'),
      },
    );
    await p.send('A');
    await p.send('B');
    expect(p.error?.type, GeminiErrorType.quota);
    await p.retry();

    expect(p.error, isNull);
    expect(p.messages.map((m) => m.text), ['A', 'satu', 'B', 'dua']);
    expect((bodies.last['contents'] as List).map((c) => c['role']), [
      'user',
      'model',
      'user',
    ]);
  });

  test('regenerate replaces the last answer without showing it to the model', () async {
    final p = await provider((n) => _text('jawaban $n'));
    await p.send('A');
    await p.regenerate();
    expect(p.messages.map((m) => m.text), ['A', 'jawaban 2']);
    expect(bodies.last['contents'], hasLength(1));
  });

  test('history sent is limited to the last ten questions', () async {
    final p = await provider((n) => _text('j$n'));
    for (var i = 1; i <= 13; i++) {
      await p.send('q$i');
    }
    final contents = bodies.last['contents'] as List;
    expect(contents.first['parts'][0]['text'], 'q4');
    expect(contents.where((c) => c['role'] == 'user'), hasLength(10));
  });

  test('a reply that arrives after a new conversation is dropped', () async {
    final gate = Completer<http.Response>();
    final p = await provider((_) => gate.future);
    final sending = p.send('Halo');
    await pumpEventQueue();
    p.startNewConversation();
    gate.complete(_text('terlambat'));
    await sending;
    expect(p.messages, isEmpty);
    expect(p.isSending, isFalse);
  });

  test('nothing is sent without a key and consent', () async {
    final p = await provider((_) => _text('x'), ready: false);
    await p.send('Halo');
    expect(bodies, isEmpty);
  });

  test('a rejected key is not saved', () async {
    final p = await provider(
      (_) => http.Response('API_KEY_INVALID', 400),
      ready: false,
    );
    await expectLater(p.saveApiKey(_key), throwsA(isA<GeminiException>()));
    expect(p.hasApiKey, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'gemini_api_key'), isNull);
  });

  test('saving keeps the key out of SharedPreferences; deleting clears all', () async {
    final p = await provider((_) => http.Response('{}', 200), ready: false);
    await p.saveApiKey('  $_key\n');
    await p.giveConsent();
    expect(p.maskedKey, '••••abcd');
    expect(await const FlutterSecureStorage().read(key: 'gemini_api_key'), _key);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().map(prefs.get), isNot(contains(_key)));

    await p.deleteApiKey();
    expect(p.hasApiKey, isFalse);
    expect(p.hasConsent, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'gemini_api_key'), isNull);
  });
}
