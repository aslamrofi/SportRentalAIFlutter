import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Application configuration and API keys loaded from `secrets/.env` or `--dart-define`.
class AppConfig {
  AppConfig._();

  static String get openAiApiKey => _readEnv('OPENAI_API_KEY');
  static String get googleMapsKey => _readEnv('GOOGLE_MAPS_KEY');
  static String get serpApiKey => _readEnv('SERP_API_KEY');
  static String get firebaseApiKey => _readEnv('FIREBASE_API_KEY');
  static String get firebaseAppId => _readEnv('FIREBASE_APP_ID');
  static String get firebaseMessagingSenderId =>
      _readEnv('FIREBASE_MESSAGING_SENDER_ID');
  static String get firebaseProjectId => _readEnv('FIREBASE_PROJECT_ID');
  static String get firebaseStorageBucket =>
      _readEnv('FIREBASE_STORAGE_BUCKET');
  static String get firebaseDatabaseUrl => _readEnv('FIREBASE_DATABASE_URL');

  static FirebaseOptions get androidFirebaseOptions => FirebaseOptions(
        apiKey: firebaseApiKey,
        appId: firebaseAppId,
        messagingSenderId: firebaseMessagingSenderId,
        projectId: firebaseProjectId,
        databaseURL: firebaseDatabaseUrl,
        storageBucket: firebaseStorageBucket,
      );

  static Future<void> load() async {
    try {
      await dotenv.load(fileName: 'secrets/.env');
    } catch (e) {
      debugPrint('Unable to load secrets/.env file: $e');
    }
  }

  static String _readEnv(String key) {
    final fromDotEnv = dotenv.isInitialized ? (dotenv.env[key] ?? '') : '';
    if (fromDotEnv.trim().isNotEmpty) return fromDotEnv.trim();

    switch (key) {
      case 'OPENAI_API_KEY':
        return const String.fromEnvironment('OPENAI_API_KEY');
      case 'GOOGLE_MAPS_KEY':
        return const String.fromEnvironment('GOOGLE_MAPS_KEY');
      case 'SERP_API_KEY':
        return const String.fromEnvironment('SERP_API_KEY');
      case 'FIREBASE_API_KEY':
        return const String.fromEnvironment('FIREBASE_API_KEY');
      case 'FIREBASE_APP_ID':
        return const String.fromEnvironment('FIREBASE_APP_ID');
      case 'FIREBASE_MESSAGING_SENDER_ID':
        return const String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
      case 'FIREBASE_PROJECT_ID':
        return const String.fromEnvironment('FIREBASE_PROJECT_ID');
      case 'FIREBASE_STORAGE_BUCKET':
        return const String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
      case 'FIREBASE_DATABASE_URL':
        return const String.fromEnvironment('FIREBASE_DATABASE_URL');
      default:
        return '';
    }
  }
}
