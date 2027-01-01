import 'dart:io';
import 'dart:io' as io;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:mime/mime.dart';

import '../generated/locale_keys.g.dart';
import '../model/api_result_status.dart';
import '../other/extra_methods.dart';

class UserRepo {
  UserRepo._();

  static final UserRepo _instance = UserRepo._();
  CollectionReference<Map<String, dynamic>> get userCollection =>
      FirebaseFirestore.instance.collection('users');
  CollectionReference<Map<String, dynamic>> get dailyParentingTipsCollection =>
      FirebaseFirestore.instance.collection('dailyParentingTips');

  factory UserRepo() {
    return _instance;
  }

  static UserRepo get instance => _instance;

  Future<UserModel?> getUserFromEmail({required String email}) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> querySnapshot =
          await userCollection.where('email', isEqualTo: email).limit(1).get();

      if (querySnapshot.docs.isNotEmpty) {
        final Map<String, dynamic> userData = querySnapshot.docs.first.data();
        return UserModel.fromJson(userData);
      } else {
        return null;
      }
    } on FirebaseException catch (e) {
      appDebugLog('FirebaseException: ${e.message}');
      return null;
    } catch (e) {
      appDebugLog('Error getting user by email: $e');
      return null;
    }
  }

  Future<UserModel?> getUserById({required String uid}) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await userCollection
          .doc(uid)
          .get();
      final Map<String, dynamic>? data = doc.data();
      if (doc.exists && data != null) {
        return UserModel.fromJson(data);
      }
      return null;
    } catch (e) {
      appDebugLog('Error getting user by id: $e');
      return null;
    }
  }

  Future<void> updateUserStreak() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    // Get user from local preferences
    final UserModel? localUser = preferences.getUserModel();
    if (localUser == null) {
      appDebugLog("No local user found");
      return;
    }

    DateTime? lastUpdate = localUser.lastStreakUpdate;
    int currentStreak = localUser.streak ?? 0;
    int newStreak = 1;

    if (lastUpdate != null) {
      final DateTime last = DateTime(
        lastUpdate.year,
        lastUpdate.month,
        lastUpdate.day,
      );
      final int diff = today.difference(last).inDays;

      if (diff == 0) {
        appDebugLog("Streak already updated today (local)");
        return;
      } else if (diff == 1) {
        newStreak = currentStreak + 1;
      } else {
        newStreak = 1; // missed a day
      }
    }

    // Update locally first
    final UserModel updatedUser = localUser.copyWith(
      streak: newStreak,
      lastStreakUpdate: today,
    );
    await preferences.saveUserModel(updatedUser);

    appDebugLog("Streak updated locally: $newStreak days");

    // Then upsert to Firestore (safe for new documents too)
    try {
      await userCollection.doc(localUser.uid).set({
        'streak': newStreak,
        'last_streak_update': today,
      }, SetOptions(merge: true));
      appDebugLog("Synced streak with Firestore successfully");
    } catch (e) {
      appDebugLog("Failed to sync streak to Firestore: $e");
    }
  }

  Future<void> updateNotification() async {
    // Get user from local preferences
    final UserModel? localUser = preferences.getUserModel();
    if (localUser == null) {
      appDebugLog("No local user found");
      return;
    }

    // Toggle & save locally first (default is ON unless explicitly disabled)
    final UserModel updatedUser = localUser.copyWith(
      isNotification: !(localUser.isNotification ?? true),
    );
    await preferences.saveUserModel(updatedUser);

    // Upsert to Firestore (set with merge = create if not exists, update if exists)
    try {
      await userCollection.doc(localUser.uid).set({
        'is_notification': updatedUser.isNotification,
      }, SetOptions(merge: true));
    } catch (e) {
      appDebugLog("Failed to update to Firestore: $e");
    }
  }

  Future<String> getTipOfTheDay() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String todayKey =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';

    // Check local cache first to avoid unnecessary Firestore reads or writes.
    final String? cachedDate = preferences.getString('tip_of_the_day_date');
    final String? cachedTip = preferences.getString('tip_of_the_day_text');
    if (cachedDate == todayKey && cachedTip != null && cachedTip.isNotEmpty) {
      return cachedTip;
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> todayQuery =
          await dailyParentingTipsCollection
              .where('is_tip_of_the_day', isEqualTo: true)
              .limit(1)
              .get();

      if (todayQuery.docs.isNotEmpty) {
        final Map<String, dynamic> data = todayQuery.docs.first.data();
        final dynamic rawDate = data['tip_date'];
        final DateTime? tipDate = rawDate is Timestamp
            ? rawDate.toDate()
            : null;
        if (tipDate != null &&
            tipDate.year == today.year &&
            tipDate.month == today.month &&
            tipDate.day == today.day) {
          final String serverTip = data['tip'] as String? ?? '';
          if (serverTip.isNotEmpty) {
            await preferences.putString('tip_of_the_day_date', todayKey);
            await preferences.putString('tip_of_the_day_text', serverTip);
            return serverTip;
          }
        }
      }

      // dailyParentingTips is read-only from clients; choose a deterministic
      // daily tip locally instead of attempting blocked client writes.
      final QuerySnapshot<Map<String, dynamic>> allDocs =
          await dailyParentingTipsCollection.get();
      if (allDocs.docs.isEmpty) return '';

      final int daySeed = today.difference(DateTime(2026, 1, 1)).inDays.abs();
      final QueryDocumentSnapshot<Map<String, dynamic>> chosen =
          allDocs.docs[daySeed % allDocs.docs.length];
      final String tipText = chosen.data()['tip'] as String? ?? '';
      if (tipText.isNotEmpty) {
        await preferences.putString('tip_of_the_day_date', todayKey);
        await preferences.putString('tip_of_the_day_text', tipText);
      }
      return tipText;
    } catch (_) {
      return cachedTip ?? '';
    }
  }

  Future<ApiResultStatus> uploadFileToFirebaseStorage({
    required File file,
    required String? referenceId,
  }) async {
    try {
      String ownerId = referenceId?.trim() ?? '';
      if (Firebase.apps.isNotEmpty) {
        final String authUid =
            FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
        if (authUid.isNotEmpty) {
          ownerId = authUid;
        }
      }
      if (ownerId.isEmpty || ownerId.toUpperCase() == 'TEST') {
        return ApiResultStatus.error(
          error: Exception('Authentication required for profile image upload.'),
        );
      }
      final String fileName = file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : 'upload.jpg';
      final String mimeType = lookupMimeType(file.path) ?? 'image/jpeg';
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('profile-images')
          .child(ownerId)
          .child(fileName);
      final SettableMetadata metadata = SettableMetadata(contentType: mimeType);
      final UploadTask uploadTask = ref.putFile(io.File(file.path), metadata);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return ApiResultStatus.data(data: downloadUrl);
    } on FirebaseException catch (e) {
      return ApiResultStatus.error(error: e);
    } on Exception catch (e) {
      return ApiResultStatus.error(error: e);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Raw `notification_preferences` map from the user document, if present.
  Future<Map<String, dynamic>?> getNotificationPreferencesMap({
    required String uid,
  }) async {
    try {
      if (uid.isEmpty) {
        return null;
      }
      final DocumentSnapshot<Map<String, dynamic>> doc = await userCollection
          .doc(uid)
          .get();
      final Map<String, dynamic>? data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }
      final Object? raw = data['notification_preferences'];
      if (raw is Map<String, dynamic>) {
        return raw;
      }
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
      return null;
    } catch (e) {
      appDebugLog('Error reading notification_preferences: $e');
      return null;
    }
  }

  /// Publishes the phone's UTC offset so server quiet hours match this device.
  Future<void> syncDeviceNotificationClock() async {
    try {
      final String uid = preferences.getUserModel()?.uid ?? '';
      final bool loggedIn =
          preferences.getBool(SharedPreference.isLogin) ?? false;
      if (!loggedIn || uid.isEmpty) {
        return;
      }
      final int offsetMinutes = DateTime.now().timeZoneOffset.inMinutes;
      await userCollection.doc(uid).set(<String, dynamic>{
        'notification_utc_offset_minutes': offsetMinutes,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Shares one daily send count with Cloud Functions.
  /// Returns false only when the shared cap is already full for today.
  /// Future scheduled dates do not overwrite today's backend cap tracker.
  Future<bool> recordNotificationSent(DateTime when) async {
    try {
      final DateTime now = DateTime.now();
      final bool isToday =
          when.year == now.year &&
          when.month == now.month &&
          when.day == now.day;
      if (!isToday) {
        return true;
      }
      final String uid = preferences.getUserModel()?.uid ?? '';
      if (uid.isEmpty) {
        return true;
      }
      final String dayKey =
          '${when.year.toString().padLeft(4, '0')}-'
          '${when.month.toString().padLeft(2, '0')}-'
          '${when.day.toString().padLeft(2, '0')}';
      final DocumentReference<Map<String, dynamic>> ref = userCollection.doc(
        uid,
      );
      return await FirebaseFirestore.instance.runTransaction<bool>((
        Transaction transaction,
      ) async {
        final DocumentSnapshot<Map<String, dynamic>> snap = await transaction
            .get(ref);
        final Map<String, dynamic> data = snap.data() ?? <String, dynamic>{};
        final String storedDay =
            data['notification_sent_day']?.toString() ?? '';
        final int storedCount = storedDay == dayKey
            ? (data['notification_sent_count'] as num?)?.toInt() ?? 0
            : 0;
        final Object? rawPrefs = data['notification_preferences'];
        final Map<String, dynamic> prefs = rawPrefs is Map
            ? Map<String, dynamic>.from(rawPrefs)
            : <String, dynamic>{};
        final int capRaw = (prefs['maxDailyCap'] as num?)?.toInt() ?? 3;
        final int cap = capRaw > 0 ? capRaw : 3;
        if (storedCount >= cap) {
          return false;
        }
        transaction.set(ref, <String, dynamic>{
          'notification_sent_day': dayKey,
          'notification_sent_count': storedCount + 1,
          'notification_utc_offset_minutes':
              DateTime.now().timeZoneOffset.inMinutes,
        }, SetOptions(merge: true));
        return true;
      });
    } catch (_) {
      return true;
    }
  }

  Future<ApiResultStatus> updateUserToFireStore({
    String? uId,
    required Map<String, dynamic> request,
  }) async {
    try {
      final String tUid = uId ?? preferences.getUserModel()?.uid ?? "";
      if (tUid.isNotEmpty) {
        // Use set with merge:true so it works even if the document doesn't exist yet
        await userCollection.doc(tUid).set(request, SetOptions(merge: true));
        return ApiResultStatus.data(data: tUid);
      } else {
        return ApiResultStatus.error(
          error: Exception(LocaleKeys.somethingWentWrong.tr()),
        );
      }
    } on FirebaseException catch (e) {
      return onFirebaseException(e);
    } on Exception catch (e) {
      return ApiResultStatus.error(error: e);
    } catch (e) {
      return ApiResultStatus.error(error: Exception(e.toString()));
    }
  }

  /// Swaps active logger between co-parents via Admin SDK callable without
  /// modifying protected user fields directly from the client.
  Future<ApiResultStatus> transferActiveLogger({
    required String currentUid,
    required String partnerUid,
  }) async {
    try {
      final String cleanCurrent = currentUid.trim();
      final String cleanPartner = partnerUid.trim();
      if (cleanCurrent.isEmpty ||
          cleanPartner.isEmpty ||
          cleanCurrent == cleanPartner ||
          Firebase.apps.isEmpty) {
        return ApiResultStatus.error(
          error: Exception(LocaleKeys.somethingWentWrong.tr()),
        );
      }
      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'transferActiveLogger',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 15)),
      );
      await callable.call<dynamic>(<String, dynamic>{
        'partnerUid': cleanPartner,
      });
      return ApiResultStatus.data(data: cleanPartner);
    } on FirebaseFunctionsException catch (e) {
      return ApiResultStatus.error(
        error: Exception(e.message ?? LocaleKeys.somethingWentWrong.tr()),
      );
    } on FirebaseException catch (e) {
      return onFirebaseException(e);
    } catch (e) {
      return ApiResultStatus.error(
        error: Exception(LocaleKeys.somethingWentWrong.tr()),
      );
    }
  }
}
