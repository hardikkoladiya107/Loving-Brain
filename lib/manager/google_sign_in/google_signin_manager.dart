import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/extra_methods.dart';

class GoogleSignInManager {
  GoogleSignInManager._internal();

  static final GoogleSignInManager _instance = GoogleSignInManager._internal();

  static GoogleSignInManager get instance => _instance;

  final GoogleSignIn signIn = GoogleSignIn.instance;
  Future<void>? _initializationFuture;
  static const String _serverClientId =
      '779880600850-18h1ttsrfpsj0r4l8vk5qehdujoedn9c.apps.googleusercontent.com';

  /// On Android, omit [serverClientId] so the plugin reads the Web client ID from
  /// `google-services.json` (avoids mismatch). Other platforms still pass it for Firebase ID tokens.
  Future<void> initialise() {
    if (_initializationFuture != null) return _initializationFuture!;

    if (kIsWeb) {
      _initializationFuture = signIn.initialize(clientId: _serverClientId);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      _initializationFuture = signIn.initialize();
    } else {
      _initializationFuture = signIn.initialize(
        clientId: _serverClientId,
        serverClientId: _serverClientId,
      );
    }
    return _initializationFuture!;
  }

  List<String> scopes = <String>[
    'https://www.googleapis.com/auth/contacts.readonly',
  ];

  Future<GoogleSignInAccount?> authenticate() async {
    try {
      if (_initializationFuture == null) {
        throw Exception(
          'Google Sign-In is not initialized. Call GoogleSignInManager.initialise() at app startup.',
        );
      }
      if (signIn.supportsAuthenticate()) {
        final GoogleSignInAccount googleUser = await signIn.authenticate(
          scopeHint: <String>['email', 'profile'],
        );
        return googleUser;
      }
      final GoogleSignInAccount? googleUser = await signIn
          .attemptLightweightAuthentication();
      if (googleUser == null) {
        throw Exception(
          AppLocale.trStatic(
            LocaleKeys.googleSignInCouldNotStart,
            'Google Sign-In could not start on this device.',
          ),
        );
      }
      return googleUser;
    } on GoogleSignInException catch (e) {
      // Android Credential Manager often reports OAuth misconfiguration as
      // `canceled` (same code as user dismiss). See google_sign_in_android README.
      if (e.code == GoogleSignInExceptionCode.canceled &&
          defaultTargetPlatform == TargetPlatform.android) {
        final String message =
            'Google Sign-In failed (Android). The system reported "canceled", which '
            'often means Firebase OAuth is misconfigured, not that you tapped back. '
            'Fix: Firebase Console → Project settings → Android app '
            '"com.app.loving_brain" → add SHA-1 and SHA-256 for the keystore you use to run '
            'this build (debug and/or release), then download a fresh google-services.json. '
            'SDK detail: ${e.description ?? "no_description"}';
        appDebugLog(message);
        throw Exception(message);
      }
      final String message =
          'Google Sign-In failed. code=${e.code.name}, description=${e.description ?? "no_description"}';
      appDebugLog(message);
      throw Exception(message);
    } on Exception catch (e) {
      appDebugLog('Google Sign-In exception: $e');
      rethrow;
    } catch (e) {
      appDebugLog('Google Sign-In unexpected error: $e');
      throw Exception('Google Sign-In unexpected error: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      e;
    }
  }

  Future<void> disconnect() async {
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (e) {
      e;
    }
  }
}
