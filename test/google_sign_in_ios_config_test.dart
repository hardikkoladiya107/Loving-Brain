import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loving_brain/firebase_options.dart';
import 'package:loving_brain/manager/google_sign_in/google_signin_manager.dart';

String _extractPlistStringValue(String xml, String key) {
  final RegExp pattern = RegExp(
    '<key>${RegExp.escape(key)}</key>\\s*<string>([^<]+)</string>',
    multiLine: true,
  );
  final RegExpMatch? match = pattern.firstMatch(xml);
  return match?.group(1)?.trim() ?? '';
}

List<String> _extractInfoPlistUrlSchemes(String xml) {
  final int keyIdx = xml.indexOf('<key>CFBundleURLTypes</key>');
  if (keyIdx < 0) {
    return <String>[];
  }
  final int startArray = xml.indexOf('<array>', keyIdx);
  if (startArray < 0) {
    return <String>[];
  }

  // Walk balanced <array> / </array> tags to isolate the full CFBundleURLTypes block.
  final RegExp arrayTag = RegExp(r'</?array>');
  int depth = 0;
  int endArray = -1;
  for (final RegExpMatch m in arrayTag.allMatches(xml, startArray)) {
    if (m.group(0) == '<array>') {
      depth++;
    } else {
      depth--;
      if (depth == 0) {
        endArray = m.end;
        break;
      }
    }
  }
  if (endArray < 0) {
    return <String>[];
  }

  final String block = xml.substring(startArray, endArray);
  final RegExp schemesArrayPattern = RegExp(
    '<key>CFBundleURLSchemes</key>\\s*<array>([\\s\\S]*?)</array>',
    multiLine: true,
  );
  final List<String> schemes = <String>[];
  for (final RegExpMatch arrayMatch in schemesArrayPattern.allMatches(block)) {
    final String inner = arrayMatch.group(1) ?? '';
    final RegExp stringPattern = RegExp('<string>([^<]+)</string>');
    for (final RegExpMatch strMatch in stringPattern.allMatches(inner)) {
      final String? value = strMatch.group(1)?.trim();
      if (value != null && value.isNotEmpty) {
        schemes.add(value);
      }
    }
  }
  return schemes;
}

String _reverseGoogleClientId(String clientId) {
  const String suffix = '.apps.googleusercontent.com';
  expect(
    clientId.endsWith(suffix),
    isTrue,
    reason:
        'Expected Google OAuth clientId ending with $suffix, got: $clientId',
  );
  final String prefix = clientId.substring(0, clientId.length - suffix.length);
  return 'com.googleusercontent.apps.$prefix';
}

void main() {
  tearDown(() {
    GoogleSignInManager.instance.resetForTest();
  });

  group('GoogleSignInManager platform config resolution', () {
    test('uses iOS clientId (never Web clientId) on iOS', () {
      final GoogleSignInInitConfig config =
          GoogleSignInManager.resolveInitConfig(
            isWeb: false,
            platform: TargetPlatform.iOS,
          );

      expect(config.clientId, equals(DefaultFirebaseOptions.ios.iosClientId));
      expect(config.clientId, isNot(equals(GoogleSignInManager.webClientId)));
      expect(config.serverClientId, equals(GoogleSignInManager.webClientId));
    });

    test('omits clientId and serverClientId on Android', () {
      final GoogleSignInInitConfig config =
          GoogleSignInManager.resolveInitConfig(
            isWeb: false,
            platform: TargetPlatform.android,
          );

      expect(config.clientId, isNull);
      expect(config.serverClientId, isNull);
    });

    test('uses Web clientId only on Web', () {
      final GoogleSignInInitConfig config =
          GoogleSignInManager.resolveInitConfig(
            isWeb: true,
            platform: TargetPlatform.iOS,
          );

      expect(config.clientId, equals(GoogleSignInManager.webClientId));
      expect(config.serverClientId, isNull);
    });

    test('never passes Web clientId as clientId on macOS', () {
      final GoogleSignInInitConfig config =
          GoogleSignInManager.resolveInitConfig(
            isWeb: false,
            platform: TargetPlatform.macOS,
          );

      expect(config.clientId, isNot(equals(GoogleSignInManager.webClientId)));
      expect(config.serverClientId, equals(GoogleSignInManager.webClientId));
    });

    test(
      'initialise dispatches iOS params once and recovers after failure',
      () async {
        int calls = 0;
        String? capturedClientId;
        String? capturedServerClientId;
        bool shouldFail = true;

        GoogleSignInManager.instance.configureForTest(
          isWeb: false,
          platform: TargetPlatform.iOS,
          initializer: ({String? clientId, String? serverClientId}) async {
            calls++;
            capturedClientId = clientId;
            capturedServerClientId = serverClientId;
            if (shouldFail) {
              throw StateError('transient init error');
            }
          },
        );

        await expectLater(
          GoogleSignInManager.instance.initialise(),
          throwsStateError,
        );
        expect(calls, equals(1));

        shouldFail = false;
        await GoogleSignInManager.instance.initialise();
        await GoogleSignInManager.instance.initialise();

        expect(calls, equals(2));
        expect(
          capturedClientId,
          equals(DefaultFirebaseOptions.ios.iosClientId),
        );
        expect(capturedServerClientId, equals(GoogleSignInManager.webClientId));
      },
    );
  });

  group('iOS Google Sign-In plist & Firebase configuration sync invariant', () {
    test(
      'Info.plist URL schemes, GIDClientID, GoogleService-Info.plist, Xcode bundle ID, and FirebaseOptions match',
      () {
        final String iosClientId = DefaultFirebaseOptions.ios.iosClientId ?? '';
        final String iosBundleId = DefaultFirebaseOptions.ios.iosBundleId ?? '';
        expect(iosClientId, isNotEmpty);
        expect(iosBundleId, isNotEmpty);

        final String expectedReversedScheme = _reverseGoogleClientId(
          iosClientId,
        );

        final String infoPlistXml = File(
          'ios/Runner/Info.plist',
        ).readAsStringSync();
        final String googleServiceXml = File(
          'ios/Runner/GoogleService-Info.plist',
        ).readAsStringSync();
        final String pbxproj = File(
          'ios/Runner.xcodeproj/project.pbxproj',
        ).readAsStringSync();
        final Map<String, dynamic> googleServicesJson =
            jsonDecode(
                  File('android/app/google-services.json').readAsStringSync(),
                )
                as Map<String, dynamic>;

        // GoogleService-Info.plist checks
        expect(
          _extractPlistStringValue(googleServiceXml, 'CLIENT_ID'),
          equals(iosClientId),
        );
        expect(
          _extractPlistStringValue(googleServiceXml, 'REVERSED_CLIENT_ID'),
          equals(expectedReversedScheme),
        );
        expect(
          _extractPlistStringValue(googleServiceXml, 'BUNDLE_ID'),
          equals(iosBundleId),
        );

        // Info.plist checks
        expect(
          _extractPlistStringValue(infoPlistXml, 'GIDClientID'),
          equals(iosClientId),
        );
        expect(
          _extractPlistStringValue(infoPlistXml, 'GIDServerClientID'),
          equals(GoogleSignInManager.webClientId),
        );
        final List<String> urlSchemes = _extractInfoPlistUrlSchemes(
          infoPlistXml,
        );
        expect(
          urlSchemes,
          contains(expectedReversedScheme),
          reason:
              'Info.plist CFBundleURLSchemes must include $expectedReversedScheme '
              'matching DefaultFirebaseOptions.ios.iosClientId.',
        );
        // Ensure URL scheme does not carry the Web client ID scheme that broke GIDSignIn.
        expect(
          urlSchemes,
          isNot(
            contains(_reverseGoogleClientId(GoogleSignInManager.webClientId)),
          ),
        );

        // Xcode bundle identifier check
        expect(pbxproj, contains('PRODUCT_BUNDLE_IDENTIFIER = $iosBundleId;'));

        // Cross-check Web & iOS OAuth clients in google-services.json
        final List<dynamic> clients =
            googleServicesJson['client'] as List<dynamic>;
        final Map<String, dynamic> primaryClient =
            clients.first as Map<String, dynamic>;
        final Map<String, dynamic> services =
            primaryClient['services'] as Map<String, dynamic>;
        final Map<String, dynamic> appInvite =
            services['appinvite_service'] as Map<String, dynamic>;
        final List<dynamic> otherClients =
            appInvite['other_platform_oauth_client'] as List<dynamic>;

        final List<String> webClientIds = otherClients
            .whereType<Map<String, dynamic>>()
            .where((Map<String, dynamic> c) => c['client_type'] == 3)
            .map((Map<String, dynamic> c) => c['client_id'].toString())
            .toList();
        final List<String> crossIosClientIds = otherClients
            .whereType<Map<String, dynamic>>()
            .where((Map<String, dynamic> c) => c['client_type'] == 2)
            .map((Map<String, dynamic> c) => c['client_id'].toString())
            .toList();

        expect(webClientIds, contains(GoogleSignInManager.webClientId));
        expect(crossIosClientIds, contains(iosClientId));
      },
    );
  });
}
