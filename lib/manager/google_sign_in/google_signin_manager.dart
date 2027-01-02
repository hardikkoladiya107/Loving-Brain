import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/firebase_options.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/other/extra_methods.dart';

/// Function signature for initializing the underlying Google Sign-In SDK.
typedef GoogleSignInInitializer =
    Future<void> Function({String? clientId, String? serverClientId});

/// Resolved platform-specific client identifiers for Google Sign-In setup.
class GoogleSignInInitConfig {
  const GoogleSignInInitConfig({this.clientId, this.serverClientId});

  final String? clientId;
  final String? serverClientId;
}

class GoogleSignInManager {
  GoogleSignInManager._internal();

  static final GoogleSignInManager _instance = GoogleSignInManager._internal();

  static GoogleSignInManager get instance => _instance;

  final GoogleSignIn signIn = GoogleSignIn.instance;
  Future<void>? _initializationFuture;
  GoogleSignInInitializer? _initializerOverride;
  bool? _isWebOverride;
  TargetPlatform? _platformOverride;

  static const String _serverClientId =
      '779880600850-18h1ttsrfpsj0r4l8vk5qehdujoedn9c.apps.googleusercontent.com';

  /// Web OAuth client ID used as [serverClientId] on mobile and [clientId] on Web.
  @visibleForTesting
  static String get webClientId => _serverClientId;

  /// Resolves the exact [clientId] and [serverClientId] for each platform.
  ///
  /// - Web uses the Web OAuth client ID as [clientId].
  /// - Android omits both so `google_sign_in_android` reads `google-services.json`.
  /// - iOS passes `DefaultFirebaseOptions.ios.iosClientId` (matching `GIDClientID`
  ///   and the reversed URL scheme in `Info.plist`) as [clientId] and [_serverClientId]
  ///   as [serverClientId], never passing the Web client ID as [clientId].
  @visibleForTesting
  static GoogleSignInInitConfig resolveInitConfig({
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    if (isWeb) {
      return const GoogleSignInInitConfig(clientId: _serverClientId);
    }
    if (platform == TargetPlatform.android) {
      return const GoogleSignInInitConfig();
    }
    if (platform == TargetPlatform.iOS) {
      final String? rawIosClientId = DefaultFirebaseOptions.ios.iosClientId
          ?.trim();
      final String? iosClientId =
          (rawIosClientId != null && rawIosClientId.isNotEmpty)
          ? rawIosClientId
          : null;
      if (iosClientId == _serverClientId) {
        throw StateError(
          'iOS Google Sign-In clientId must not be set to the Web serverClientId.',
        );
      }
      return GoogleSignInInitConfig(
        clientId: iosClientId,
        serverClientId: _serverClientId,
      );
    }
    final String? rawMacClientId = DefaultFirebaseOptions.macos.iosClientId
        ?.trim();
    final String? macClientId =
        (rawMacClientId != null &&
            rawMacClientId.isNotEmpty &&
            rawMacClientId != _serverClientId)
        ? rawMacClientId
        : null;
    return GoogleSignInInitConfig(
      clientId: macClientId,
      serverClientId: _serverClientId,
    );
  }

  /// Configures test overrides for verifying platform initialization paths.
  @visibleForTesting
  void configureForTest({
    GoogleSignInInitializer? initializer,
    bool? isWeb,
    TargetPlatform? platform,
  }) {
    _initializationFuture = null;
    _initializerOverride = initializer;
    _isWebOverride = isWeb;
    _platformOverride = platform;
  }

  /// Resets test overrides after a unit test finishes.
  @visibleForTesting
  void resetForTest() {
    _initializationFuture = null;
    _initializerOverride = null;
    _isWebOverride = null;
    _platformOverride = null;
  }

  /// Initializes Google Sign-In once for the active platform, retrying cleanly
  /// if a prior initialization attempt failed.
  Future<void> initialise() {
    if (_initializationFuture != null) {
      return _initializationFuture!;
    }

    final GoogleSignInInitConfig config = resolveInitConfig(
      isWeb: _isWebOverride ?? kIsWeb,
      platform: _platformOverride ?? defaultTargetPlatform,
    );

    final GoogleSignInInitializer initializer =
        _initializerOverride ??
        ({String? clientId, String? serverClientId}) => signIn.initialize(
          clientId: clientId,
          serverClientId: serverClientId,
        );

    late final Future<void> pendingInit;
    pendingInit =
        initializer(
          clientId: config.clientId,
          serverClientId: config.serverClientId,
        ).catchError((Object error, StackTrace stackTrace) {
          if (identical(_initializationFuture, pendingInit)) {
            _initializationFuture = null;
          }
          Error.throwWithStackTrace(error, stackTrace);
        });

    _initializationFuture = pendingInit;
    return pendingInit;
  }

  List<String> scopes = <String>[
    'https://www.googleapis.com/auth/contacts.readonly',
  ];

  Future<GoogleSignInAccount?> authenticate() async {
    try {
      await initialise();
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
    } on PlatformException catch (e) {
      final String detail = (e.message?.trim().isNotEmpty ?? false)
          ? e.message!.trim()
          : (e.details?.toString() ?? 'unknown_error');
      final String message = 'Google Sign-In failed (${e.code}): $detail';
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
