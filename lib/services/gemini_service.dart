import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

enum GeminiErrorType {
  invalidKey,
  permission,
  billing,
  quota,
  modelNotFound,
  blocked,
  network,
  timeout,
  server,
  badRequest,
  emptyReply,
}

class GeminiException implements Exception {
  final GeminiErrorType type;
  const GeminiException(this.type);

  /// User-facing text. Never contains the key or the raw server response.
  String get message {
    switch (type) {
      case GeminiErrorType.invalidKey:
        return 'API key ditolak Google. Periksa lagi key-nya. Kalau key baru saja dibuat, tunggu sekitar satu menit lalu coba lagi.';
      case GeminiErrorType.permission:
        return 'API key ini tidak punya izin memakai Gemini. Cek status project dan key di Google AI Studio.';
      case GeminiErrorType.billing:
        return 'Google menolak permintaan karena status billing atau saldo project. Cek halaman Billing di Google AI Studio.';
      case GeminiErrorType.quota:
        return 'Kuota Gemini sedang habis. Tunggu sebentar, atau ganti model di Pengaturan.';
      case GeminiErrorType.modelNotFound:
        return 'Model AI ini tidak tersedia untuk key-mu. Pilih model lain di Pengaturan.';
      case GeminiErrorType.blocked:
        return 'Google tidak memberi jawaban untuk pertanyaan ini karena filter keamanannya. Coba ubah pertanyaannya.';
      case GeminiErrorType.network:
        return 'Tidak bisa terhubung ke Google. Periksa koneksi internetmu.';
      case GeminiErrorType.timeout:
        return 'Google terlalu lama menjawab. Coba lagi.';
      case GeminiErrorType.server:
        return 'Layanan Gemini sedang bermasalah atau penuh. Coba lagi beberapa saat lagi.';
      case GeminiErrorType.badRequest:
        return 'Permintaan ditolak Gemini. Coba mulai percakapan baru atau ganti model.';
      case GeminiErrorType.emptyReply:
        return 'Gemini tidak mengirim jawaban. Coba lagi.';
    }
  }

  @override
  String toString() => 'GeminiException(${type.name})';
}

class GeminiFunctionCall {
  final String? id;
  final String name;
  final Map<String, dynamic> args;
  const GeminiFunctionCall({this.id, required this.name, required this.args});
}

class GeminiReply {
  /// The model turn exactly as received. It must be sent back unchanged,
  /// because its parts carry the thought signatures the API validates.
  final Map<String, dynamic> content;
  final String text;
  final List<GeminiFunctionCall> functionCalls;
  final bool isTruncated;

  const GeminiReply({
    required this.content,
    required this.text,
    required this.functionCalls,
    this.isTruncated = false,
  });
}

/// Thin REST client for the Gemini API. `generateContent` is stateless, so
/// the conversation history isn't stored in the API as a resource.
/// https://ai.google.dev/gemini-api/docs/generate-content/text-generation
class GeminiService {
  static const _host = 'generativelanguage.googleapis.com';

  final http.Client _client;
  final Duration timeout;
  final Duration retryDelay;

  GeminiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 90),
    this.retryDelay = const Duration(seconds: 2),
  }) : _client = client ?? http.Client();

  // The key travels in a header, not the URL, so it can't leak through logs.
  Map<String, String> _headers(String apiKey) => {
    'x-goog-api-key': apiKey,
    'Content-Type': 'application/json',
  };

  /// Checks that the key is accepted and can see [model]. Sends no user data.
  Future<void> verifyKey({required String apiKey, required String model}) async {
    final response = await _guard(
      () => _client.get(
        Uri.https(_host, '/v1beta/models/$model'),
        headers: _headers(apiKey),
      ),
    );
    if (response.statusCode != 200) throw _errorFrom(response);
  }

  Future<GeminiReply> generate({
    required String apiKey,
    required String model,
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
    List<Map<String, dynamic>> functionDeclarations = const [],
    bool allowFunctionCalls = true,
  }) async {
    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': contents,
      if (functionDeclarations.isNotEmpty) ...{
        'tools': [
          {'functionDeclarations': functionDeclarations},
        ],
        'toolConfig': {
          'functionCallingConfig': {
            'mode': allowFunctionCalls ? 'AUTO' : 'NONE',
          },
        },
      },
    });

    Future<http.Response> post() => _guard(
      () => _client.post(
        Uri.https(_host, '/v1beta/models/$model:generateContent'),
        headers: _headers(apiKey),
        body: body,
      ),
    );

    var response = await post();
    if (response.statusCode >= 500) {
      await Future<void>.delayed(retryDelay);
      response = await post();
    }
    if (response.statusCode != 200) throw _errorFrom(response);
    return _parse(response);
  }

  Future<http.Response> _guard(Future<http.Response> Function() send) async {
    try {
      return await send().timeout(timeout);
    } on TimeoutException {
      throw const GeminiException(GeminiErrorType.timeout);
    } catch (_) {
      // SocketException, HandshakeException, ClientException, ...
      throw const GeminiException(GeminiErrorType.network);
    }
  }

  GeminiReply _parse(http.Response response) {
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const GeminiException(GeminiErrorType.server);
    }

    final candidates = json['candidates'] as List? ?? const [];
    if (candidates.isEmpty) {
      final feedback = json['promptFeedback'] as Map?;
      throw GeminiException(
        feedback?['blockReason'] != null
            ? GeminiErrorType.blocked
            : GeminiErrorType.emptyReply,
      );
    }

    final candidate = candidates.first as Map<String, dynamic>;
    final finishReason = candidate['finishReason'] as String?;
    final content = candidate['content'] as Map<String, dynamic>? ?? const {};
    final parts = (content['parts'] as List? ?? const [])
        .cast<Map<String, dynamic>>();

    final text = parts
        .where((p) => p['thought'] != true)
        .map((p) => p['text'] as String? ?? '')
        .join()
        .trim();
    final calls = [
      for (final p in parts)
        if (p['functionCall'] case final Map<String, dynamic> call)
          GeminiFunctionCall(
            id: call['id'] as String?,
            name: call['name'] as String? ?? '',
            args: (call['args'] as Map?)?.cast<String, dynamic>() ?? const {},
          ),
    ];

    if (text.isEmpty && calls.isEmpty) {
      const blockedReasons = {
        'SAFETY',
        'PROHIBITED_CONTENT',
        'BLOCKLIST',
        'SPII',
        'RECITATION',
      };
      throw GeminiException(
        blockedReasons.contains(finishReason)
            ? GeminiErrorType.blocked
            : GeminiErrorType.emptyReply,
      );
    }

    return GeminiReply(
      content: {...content, 'role': 'model'},
      text: text,
      functionCalls: calls,
      isTruncated: finishReason == 'MAX_TOKENS',
    );
  }

  GeminiException _errorFrom(http.Response response) {
    final body = response.body;
    final type = switch (response.statusCode) {
      400 when body.contains('API_KEY_INVALID') => GeminiErrorType.invalidKey,
      400 when body.contains('FAILED_PRECONDITION') => GeminiErrorType.billing,
      401 => GeminiErrorType.invalidKey,
      402 => GeminiErrorType.billing,
      403 => GeminiErrorType.permission,
      404 => GeminiErrorType.modelNotFound,
      429 => GeminiErrorType.quota,
      >= 500 => GeminiErrorType.server,
      _ => GeminiErrorType.badRequest,
    };
    return GeminiException(type);
  }
}
