import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myduit/config/app_theme.dart';
import 'package:myduit/providers/ai_consultation_provider.dart';
import 'package:myduit/screens/ai_consultation_screen.dart';
import 'package:myduit/services/gemini_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    required bool connected,
    MockClientHandler? handler,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues(
      connected ? {'gemini_api_key': 'test-key-1234567890-abcd'} : {},
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AiConsultationProvider(
          gemini: GeminiService(
            client: MockClient(handler ?? (_) async => http.Response('{}', 200)),
            retryDelay: Duration.zero,
          ),
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const AiConsultationScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('without a key it leads to the key screen, which can save one', (tester) async {
    await pumpScreen(tester, connected: false);
    await tester.tap(find.text('Atur API key'));
    await tester.pumpAndSettle();
    expect(find.text('Hubungkan Google AI Studio'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'test-key-1234567890-abcd');
    await tester.ensureVisible(find.text('Tes dan simpan'));
    await tester.tap(find.text('Tes dan simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Konsultasi AI siap dipakai'), findsOneWidget);
    expect(find.textContaining('test-key'), findsNothing);

    await tester.tap(find.text('Mulai konsultasi'));
    await tester.pumpAndSettle();
    expect(find.text('Apa yang ingin kamu tanyakan?'), findsOneWidget);
  });

  testWidgets('asks for consent first and sends nothing when declined', (tester) async {
    var requests = 0;
    await pumpScreen(
      tester,
      connected: true,
      handler: (_) async {
        requests++;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Mulai dari **dana darurat**.\n- Sisihkan tiap gajian'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      },
    );

    await tester.tap(find.text('Berapa yang bisa kutabung bulan depan?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(requests, 0);

    await tester.tap(find.text('Berapa yang bisa kutabung bulan depan?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setuju dan kirim'));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(
      find.textContaining('Mulai dari dana darurat.\n•  Sisihkan', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Jawab ulang'), findsOneWidget);
  });

  testWidgets('a rejected key offers the key screen', (tester) async {
    await pumpScreen(
      tester,
      connected: true,
      handler: (_) async => http.Response('API_KEY_INVALID', 400),
    );
    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setuju dan kirim'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan belum terjawab'), findsOneWidget);
    expect(find.text('Periksa API key'), findsOneWidget);
  });
}
