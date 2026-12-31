import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myduit/services/gemini_service.dart';

GeminiService _service(MockClientHandler handler) =>
    GeminiService(client: MockClient(handler), retryDelay: Duration.zero);

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

Future<GeminiReply> _generate(GeminiService service) => service.generate(
  apiKey: 'secret-key',
  model: 'gemini-helium',
  systemInstruction: 'sistem',
  contents: [
    {
      'role': 'user',
      'parts': [
        {'text': 'halo'},
      ],
    },
  ],
);

Matcher _throwsGemini(GeminiErrorType type) =>
    throwsA(isA<GeminiException>().having((e) => e.type, 'type', type));

void main() {
  test('sends the key in a header and never in the URL', () async {
    late http.Request request;
    await _generate(
      _service((r) async {
        request = r;
        return _json({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Halo “Pojan” 👋'},
                ],
              },
              'finishReason': 'STOP',
            },
          ],
        });
      }),
    );
    expect(request.headers['x-goog-api-key'], 'secret-key');
    expect(request.url.toString(), isNot(contains('secret-key')));
    expect(request.body, isNot(contains('secret-key')));
    expect(request.url.path, '/v1beta/models/gemini-helium:generateContent');
  });

  test('keeps thought signatures, skips thoughts, reads function calls', () async {
    final parts = [
      {'text': 'pikiran', 'thought': true},
      {
        'functionCall': {
          'id': 'a1',
          'name': 'posisi_keuangan',
          'args': <String, dynamic>{},
        },
        'thoughtSignature': 'SIG',
      },
    ];
    final reply = await _generate(
      _service(
        (_) async => _json({
          'candidates': [
            {
              'content': {'role': 'model', 'parts': parts},
            },
          ],
        }),
      ),
    );
    expect(reply.text, isEmpty);
    expect(reply.functionCalls.single.id, 'a1');
    expect(reply.content['parts'], parts);
  });

  test('maps HTTP errors to a type', () async {
    final cases = {
      (400, 'API_KEY_INVALID'): GeminiErrorType.invalidKey,
      (400, 'FAILED_PRECONDITION'): GeminiErrorType.billing,
      (400, 'INVALID_ARGUMENT'): GeminiErrorType.badRequest,
      (401, ''): GeminiErrorType.invalidKey,
      (402, ''): GeminiErrorType.billing,
      (403, ''): GeminiErrorType.permission,
      (404, ''): GeminiErrorType.modelNotFound,
      (429, ''): GeminiErrorType.quota,
      (503, ''): GeminiErrorType.server,
    };
    for (final MapEntry(key: (status, body), value: type) in cases.entries) {
      await expectLater(
        _generate(_service((_) async => http.Response(body, status))),
        _throwsGemini(type),
        reason: '$status $body',
      );
    }
  });

  test('retries once after a server error', () async {
    var calls = 0;
    final reply = await _generate(
      _service((_) async {
        calls++;
        if (calls == 1) return http.Response('', 503);
        return _json({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'ok'},
                ],
              },
            },
          ],
        });
      }),
    );
    expect(calls, 2);
    expect(reply.text, 'ok');
  });

  test('network failure, blocked prompt and empty reply', () async {
    await expectLater(
      _generate(_service((_) async => throw http.ClientException('putus'))),
      _throwsGemini(GeminiErrorType.network),
    );
    await expectLater(
      _generate(
        _service(
          (_) async => _json({
            'promptFeedback': {'blockReason': 'SAFETY'},
          }),
        ),
      ),
      _throwsGemini(GeminiErrorType.blocked),
    );
    await expectLater(
      _generate(_service((_) async => _json({'candidates': []}))),
      _throwsGemini(GeminiErrorType.emptyReply),
    );
  });
}
