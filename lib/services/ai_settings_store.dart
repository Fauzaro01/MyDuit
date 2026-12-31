import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the AI consultation settings live.
///
/// The API key goes to the platform's secure storage (Android Keystore), never
/// to SQLite or SharedPreferences, so no app backup can contain it.
class AiSettingsStore {
  static const _apiKeyKey = 'gemini_api_key';
  static const _modelKey = 'ai_model_id';
  static const _consentKey = 'ai_data_consent_v1';

  final FlutterSecureStorage _secure;

  const AiSettingsStore({FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  Future<String?> readApiKey() => _secure.read(key: _apiKeyKey);

  Future<void> writeApiKey(String key) =>
      _secure.write(key: _apiKeyKey, value: key);

  Future<void> deleteApiKey() => _secure.delete(key: _apiKeyKey);

  Future<String?> readModel() async =>
      (await SharedPreferences.getInstance()).getString(_modelKey);

  Future<void> writeModel(String model) async =>
      (await SharedPreferences.getInstance()).setString(_modelKey, model);

  Future<bool> readConsent() async =>
      (await SharedPreferences.getInstance()).getBool(_consentKey) ?? false;

  Future<void> writeConsent(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_consentKey, value);
}
