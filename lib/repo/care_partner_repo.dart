import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/core/payment_provider.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:url_launcher/url_launcher.dart';

class RedeemPartnerCodeResult {
  const RedeemPartnerCodeResult({
    required this.ok,
    this.reason = '',
    this.message = '',
    this.clinicPartner,
    this.carePass,
  });

  final bool ok;
  final String reason;
  final String message;
  final ClinicPartnerModel? clinicPartner;
  final CarePassModel? carePass;
}

class PartnerCodePreviewResult {
  const PartnerCodePreviewResult({
    required this.ok,
    this.code = '',
    this.reason = '',
    this.message = '',
    this.clinicPartner,
    this.sponsoredDurationDays = 180,
    this.previewExpiresAt,
  });

  final bool ok;
  final String code;
  final String reason;
  final String message;
  final ClinicPartnerModel? clinicPartner;
  final int sponsoredDurationDays;
  final DateTime? previewExpiresAt;
}

/// Singleton repository managing the Clinic Care Partner ARR Layer:
/// Care Pass linking/renewal, Care Timeline visits, Vaccination & Routine Care
/// events, Pre-OPD Briefs, Program entitlements/progress, and My Experts bookings.
class CarePartnerRepo {
  CarePartnerRepo._();

  static final CarePartnerRepo _instance = CarePartnerRepo._();
  factory CarePartnerRepo() => _instance;
  static CarePartnerRepo get instance => _instance;

  PaymentProvider? _customPaymentProvider;

  PaymentProvider get _effectivePaymentProvider =>
      _customPaymentProvider ?? PaymentProviderHub.instance.provider;

  void setPaymentProvider(PaymentProvider? provider) {
    _customPaymentProvider = provider;
  }

  FirebaseFunctions get _functions => FirebaseFunctions.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CarePartnerSnapshot? _cachedSnapshot;
  String _cachedUid = '';
  String _cachedChildId = '';
  final Map<String, DateTime> _lastScheduleSyncAt = <String, DateTime>{};
  final Map<String, Future<void>> _inFlightScheduleSyncs =
      <String, Future<void>>{};
  final Map<String, ClinicPartnerModel> _clinicCache =
      <String, ClinicPartnerModel>{};
  static const Duration _scheduleSyncTtl = Duration(minutes: 10);
  CarePartnerSnapshot? get cachedSnapshot => _cachedSnapshot;

  /// Returns the cached snapshot when it belongs to the active user and
  /// optionally matching [childId], avoiding spinner flashes across screens.
  CarePartnerSnapshot? cachedSnapshotFor({String? childId}) {
    if (_cachedSnapshot == null) {
      return null;
    }
    final String uid = _currentUid();
    if (uid.isEmpty || _cachedUid != uid) {
      return null;
    }
    final String normalizedChild = childId?.trim() ?? '';
    if (normalizedChild.isNotEmpty && _cachedChildId != normalizedChild) {
      return null;
    }
    return _cachedSnapshot;
  }

  void clearCache() {
    _cachedSnapshot = null;
    _cachedUid = '';
    _cachedChildId = '';
    _lastScheduleSyncAt.clear();
    _inFlightScheduleSyncs.clear();
    _clinicCache.clear();
  }

  bool _isScheduleSyncFresh(String childId) {
    final DateTime? last = _lastScheduleSyncAt[childId];
    if (last == null) {
      return false;
    }
    return DateTime.now().difference(last) < _scheduleSyncTtl;
  }

  Future<void> _syncChildCareEventsDeduped(String childId) {
    final Future<void>? existing = _inFlightScheduleSyncs[childId];
    if (existing != null) {
      return existing;
    }
    final Future<void> run = _functions
        .httpsCallable('syncChildCareEvents')
        .call(<String, dynamic>{'childId': childId})
        .then((_) {
          _lastScheduleSyncAt[childId] = DateTime.now();
        })
        .catchError((_) {
          // Offline or un-synced child gracefully falls back to existing docs.
        })
        .whenComplete(() {
          _inFlightScheduleSyncs.remove(childId);
        });
    _inFlightScheduleSyncs[childId] = run;
    return run;
  }

  String _formatError(Object error) {
    if (error is FirebaseFunctionsException) {
      final String msg = error.message?.trim() ?? '';
      final String code = error.code.trim().toLowerCase();
      if (msg.isNotEmpty &&
          msg.toUpperCase() != 'INTERNAL' &&
          code != 'internal') {
        return msg;
      }
      return AppLocale.trStatic(
        LocaleKeys.somethingWentWrongSync,
        'Something went wrong while syncing. Please try again.',
      );
    }
    if (error is FirebaseException) {
      final String msg = error.message?.trim() ?? '';
      if (msg.isNotEmpty && msg.toUpperCase() != 'INTERNAL') {
        return msg;
      }
    }
    final String fallback = error
        .toString()
        .replaceAll('Exception: ', '')
        .trim();
    if (fallback.isEmpty || fallback.toUpperCase() == 'INTERNAL') {
      return AppLocale.trStatic(
        LocaleKeys.somethingWentWrongUpdate,
        'Something went wrong while updating. Please try again.',
      );
    }
    return fallback;
  }

  String _currentUid() {
    try {
      if (Firebase.apps.isEmpty) {
        return preferences.getUserModel()?.uid ?? '';
      }
      return FirebaseAuth.instance.currentUser?.uid ??
          preferences.getUserModel()?.uid ??
          '';
    } catch (_) {
      return preferences.getUserModel()?.uid ?? '';
    }
  }

  String normalizeCode(String rawInput) {
    final String trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (trimmed.contains('://') || trimmed.includesCodeParam) {
      final Uri? parsed = Uri.tryParse(trimmed);
      if (parsed != null) {
        final String? queryCode = parsed.queryParameters['code'];
        if (queryCode != null && queryCode.trim().isNotEmpty) {
          return queryCode.trim().toUpperCase();
        }
        if (parsed.pathSegments.isNotEmpty) {
          return parsed.pathSegments.last.trim().toUpperCase();
        }
      }
    }
    return trimmed.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  }

  Future<ApiResultStatus<CarePartnerSnapshot>> loadSnapshot({
    String? childId,
    bool syncCareSchedule = true,
    bool forceSyncSchedule = false,
  }) async {
    final String uid = _currentUid();
    if (uid.isEmpty || Firebase.apps.isEmpty) {
      final CarePartnerSnapshot empty =
          (_cachedSnapshot != null && _cachedUid == uid && uid.isNotEmpty)
          ? _cachedSnapshot!
          : CarePartnerSnapshot(carePass: CarePassModel(familyId: uid));
      _cachedSnapshot = empty;
      _cachedUid = uid;
      return ApiResultStatus<CarePartnerSnapshot>.data(data: empty);
    }

    try {
      if (_cachedUid.isNotEmpty && _cachedUid != uid) {
        clearCache();
      }
      final ChildModel? activeChild = preferences.getChildModel();
      final String resolvedChildId =
          (childId != null && childId.trim().isNotEmpty)
          ? childId.trim()
          : (activeChild?.reference?.id ?? '');

      if (syncCareSchedule && resolvedChildId.isNotEmpty) {
        if (forceSyncSchedule) {
          await _syncChildCareEventsDeduped(resolvedChildId);
        } else if (!_isScheduleSyncFresh(resolvedChildId)) {
          // Never block UI reads on Cloud Function cold start when docs exist;
          // sync in background and let the parent proceed instantaneously.
          unawaited(_syncChildCareEventsDeduped(resolvedChildId));
        }
      }

      final String childOrFamilyField = resolvedChildId.isNotEmpty
          ? 'child_id'
          : 'family_id';
      final String childOrFamilyValue = resolvedChildId.isNotEmpty
          ? resolvedChildId
          : uid;
      final String? preKnownClinicId =
          _cachedSnapshot?.carePass.clinicPartnerId?.trim().isNotEmpty == true
          ? _cachedSnapshot!.carePass.clinicPartnerId!.trim()
          : preferences.getUserModel()?.clinicPartnerId?.trim();
      final String primaryParentUid =
          activeChild?.primaryParentUid?.trim() ?? '';
      final String? sharedFamilyId =
          (primaryParentUid.isNotEmpty && primaryParentUid != uid)
          ? primaryParentUid
          : null;

      DocumentSnapshot<Map<String, dynamic>>? passSnap;
      DocumentSnapshot<Map<String, dynamic>>? sharedPassSnap;
      DocumentSnapshot<Map<String, dynamic>>? prefetchedClinicSnap;
      QuerySnapshot<Map<String, dynamic>>? evSnap;
      QuerySnapshot<Map<String, dynamic>>? visitSnap;
      QuerySnapshot<Map<String, dynamic>>? entSnap;
      QuerySnapshot<Map<String, dynamic>>? sharedEntSnap;
      QuerySnapshot<Map<String, dynamic>>? progSnap;
      QuerySnapshot<Map<String, dynamic>>? sharedProgSnap;
      QuerySnapshot<Map<String, dynamic>>? briefSnap;
      QuerySnapshot<Map<String, dynamic>>? bookingSnap;
      QuerySnapshot<Map<String, dynamic>>? optSnap;

      await Future.wait<void>(<Future<void>>[
        _db.collection('care_passes').doc(uid).get().then((
          DocumentSnapshot<Map<String, dynamic>> s,
        ) {
          passSnap = s;
        }),
        if (sharedFamilyId != null)
          _db
              .collection('care_passes')
              .doc(sharedFamilyId)
              .get()
              .then((DocumentSnapshot<Map<String, dynamic>> s) {
                sharedPassSnap = s;
              })
              .catchError((_) {}),
        if (preKnownClinicId != null && preKnownClinicId.isNotEmpty)
          _db
              .collection('clinic_partners')
              .doc(preKnownClinicId)
              .get()
              .then((DocumentSnapshot<Map<String, dynamic>> s) {
                prefetchedClinicSnap = s;
              })
              .catchError((_) {}),
        if (resolvedChildId.isNotEmpty)
          _db
              .collection('child_care_events')
              .where('child_id', isEqualTo: resolvedChildId)
              .get()
              .then((QuerySnapshot<Map<String, dynamic>> s) {
                evSnap = s;
              }),
        _db
            .collection('clinic_visits')
            .where(childOrFamilyField, isEqualTo: childOrFamilyValue)
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> s) {
              visitSnap = s;
            }),
        _db
            .collection('program_entitlements')
            .where('family_id', isEqualTo: uid)
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> s) {
              entSnap = s;
            }),
        if (sharedFamilyId != null)
          _db
              .collection('program_entitlements')
              .where('family_id', isEqualTo: sharedFamilyId)
              .get()
              .then((QuerySnapshot<Map<String, dynamic>> s) {
                sharedEntSnap = s;
              })
              .catchError((_) {}),
        _db
            .collection('program_progress')
            .where('family_id', isEqualTo: uid)
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> s) {
              progSnap = s;
            }),
        if (sharedFamilyId != null)
          _db
              .collection('program_progress')
              .where('family_id', isEqualTo: sharedFamilyId)
              .get()
              .then((QuerySnapshot<Map<String, dynamic>> s) {
                sharedProgSnap = s;
              })
              .catchError((_) {}),
        _db
            .collection('pre_opd_briefs')
            .where(childOrFamilyField, isEqualTo: childOrFamilyValue)
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> s) {
              briefSnap = s;
            }),
        _db
            .collection('expert_bookings')
            .where('family_id', isEqualTo: uid)
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> s) {
              bookingSnap = s;
            }),
        _db
            .collection('optional_child_vaccines')
            .where(childOrFamilyField, isEqualTo: childOrFamilyValue)
            .get()
            .then((QuerySnapshot<Map<String, dynamic>> s) {
              optSnap = s;
            })
            .catchError((_) {
              // Optional vaccines list degrades gracefully if rules block read.
            }),
      ]);

      // First-time child with DOB/EDD but zero synced events yet: wait once
      // for initial schedule generation, then re-fetch child_care_events only.
      final bool hasDobOrEdd = activeChild?.effectiveDobOrEdd != null;
      if (syncCareSchedule &&
          !forceSyncSchedule &&
          resolvedChildId.isNotEmpty &&
          hasDobOrEdd &&
          (evSnap == null || evSnap!.docs.isEmpty)) {
        await _syncChildCareEventsDeduped(resolvedChildId);
        evSnap = await _db
            .collection('child_care_events')
            .where('child_id', isEqualTo: resolvedChildId)
            .get();
      }

      CarePassModel carePass = CarePassModel(familyId: uid);
      final CarePassModel? ownPass =
          (passSnap != null && passSnap!.exists && passSnap!.data() != null)
          ? CarePassModel.fromMap(passSnap!.data()!, id: passSnap!.id)
          : null;
      final CarePassModel? linkedPass =
          (sharedPassSnap != null &&
              sharedPassSnap!.exists &&
              sharedPassSnap!.data() != null)
          ? CarePassModel.fromMap(
              sharedPassSnap!.data()!,
              id: sharedPassSnap!.id,
            )
          : null;
      if (ownPass != null &&
          (ownPass.hasFullProgramAccess() || linkedPass == null)) {
        carePass = ownPass;
      } else if (linkedPass != null) {
        carePass = linkedPass;
      } else {
        final UserModel? user = preferences.getUserModel();
        if (user?.clinicPartnerId != null &&
            user!.clinicPartnerId!.trim().isNotEmpty) {
          carePass = CarePassModel(
            familyId: uid,
            clinicPartnerId: user.clinicPartnerId,
            passType: user.carePassType == 'personal_pass'
                ? CarePassType.personalPass
                : CarePassType.clinicSponsored,
            expiresAt: user.carePassExpiresAt,
            status: CarePassStatus.active,
          );
        }
      }

      ClinicPartnerModel? clinicPartner;
      if (carePass.isLinkedToClinic &&
          carePass.clinicPartnerId != null &&
          carePass.clinicPartnerId!.isNotEmpty) {
        final String linkedClinicId = carePass.clinicPartnerId!;
        if (linkedClinicId == preKnownClinicId &&
            prefetchedClinicSnap != null &&
            prefetchedClinicSnap!.exists &&
            prefetchedClinicSnap!.data() != null) {
          clinicPartner = ClinicPartnerModel.fromMap(
            prefetchedClinicSnap!.data()!,
            id: prefetchedClinicSnap!.id,
          );
          _clinicCache[linkedClinicId] = clinicPartner;
        } else {
          try {
            final DocumentSnapshot<Map<String, dynamic>> clinicSnap = await _db
                .collection('clinic_partners')
                .doc(linkedClinicId)
                .get();
            if (clinicSnap.exists && clinicSnap.data() != null) {
              clinicPartner = ClinicPartnerModel.fromMap(
                clinicSnap.data()!,
                id: clinicSnap.id,
              );
              _clinicCache[linkedClinicId] = clinicPartner;
            }
          } catch (_) {
            // Offline fallback handled below.
          }
        }
        clinicPartner ??=
            _clinicCache[linkedClinicId] ??
            (_cachedSnapshot?.clinicPartner?.clinicPartnerId == linkedClinicId
                ? _cachedSnapshot?.clinicPartner
                : null) ??
            ClinicPartnerModel(
              clinicPartnerId: linkedClinicId,
              name: carePass.clinicSponsorName.isNotEmpty
                  ? carePass.clinicSponsorName
                  : AppLocale.trStatic(
                      LocaleKeys.partnerClinicDefault,
                      'Partner Clinic',
                    ),
            );
      }

      final List<ChildCareEventModel> careEvents = <ChildCareEventModel>[];
      if (evSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in evSnap!.docs) {
          careEvents.add(ChildCareEventModel.fromMap(doc.data()));
        }
        careEvents.sort((ChildCareEventModel a, ChildCareEventModel b) {
          final DateTime da = a.recommendedWindowStart ?? DateTime(2100);
          final DateTime db = b.recommendedWindowStart ?? DateTime(2100);
          return da.compareTo(db);
        });
      }

      final List<ClinicVisitModel> visits = <ClinicVisitModel>[];
      if (visitSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in visitSnap!.docs) {
          visits.add(ClinicVisitModel.fromMap(doc.data(), id: doc.id));
        }
        visits.sort((ClinicVisitModel a, ClinicVisitModel b) {
          final DateTime da =
              a.completedAt ?? a.bookedAt ?? a.dueAt ?? DateTime(1970);
          final DateTime db =
              b.completedAt ?? b.bookedAt ?? b.dueAt ?? DateTime(1970);
          return db.compareTo(da);
        });
      }

      final Map<String, ProgramEntitlementModel> entitlements =
          <String, ProgramEntitlementModel>{};
      if (sharedEntSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in sharedEntSnap!.docs) {
          final ProgramEntitlementModel model = ProgramEntitlementModel.fromMap(
            doc.data(),
          );
          if (model.programId.isNotEmpty) {
            entitlements[model.programId] = model;
          }
        }
      }
      if (entSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in entSnap!.docs) {
          final ProgramEntitlementModel model = ProgramEntitlementModel.fromMap(
            doc.data(),
          );
          if (model.programId.isNotEmpty) {
            entitlements[model.programId] = model;
          }
        }
      }

      final Map<String, ProgramProgressModel> progressMap =
          <String, ProgramProgressModel>{};
      if (sharedProgSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in sharedProgSnap!.docs) {
          final ProgramProgressModel model = ProgramProgressModel.fromMap(
            doc.data(),
          );
          if (model.programId.isNotEmpty) {
            progressMap[model.programId] = model;
          }
        }
      }
      if (progSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in progSnap!.docs) {
          final ProgramProgressModel model = ProgramProgressModel.fromMap(
            doc.data(),
          );
          if (model.programId.isNotEmpty) {
            progressMap[model.programId] = model;
          }
        }
      }

      final List<PreOpdBriefModel> briefs = <PreOpdBriefModel>[];
      if (briefSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in briefSnap!.docs) {
          briefs.add(PreOpdBriefModel.fromMap(doc.data(), id: doc.id));
        }
        briefs.sort(
          (PreOpdBriefModel a, PreOpdBriefModel b) =>
              b.createdAt.compareTo(a.createdAt),
        );
      }

      final List<ExpertBookingModel> expertBookings = <ExpertBookingModel>[];
      if (bookingSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in bookingSnap!.docs) {
          expertBookings.add(
            ExpertBookingModel.fromMap(doc.data(), id: doc.id),
          );
        }
        expertBookings.sort(
          (ExpertBookingModel a, ExpertBookingModel b) =>
              b.createdAt.compareTo(a.createdAt),
        );
      }

      final List<OptionalChildVaccineModel> optionalVaccines =
          <OptionalChildVaccineModel>[];
      if (optSnap != null) {
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in optSnap!.docs) {
          optionalVaccines.add(
            OptionalChildVaccineModel.fromMap(doc.data(), id: doc.id),
          );
        }
        optionalVaccines.sort((
          OptionalChildVaccineModel a,
          OptionalChildVaccineModel b,
        ) {
          final DateTime da = a.createdAt ?? DateTime(1970);
          final DateTime db = b.createdAt ?? DateTime(1970);
          return db.compareTo(da);
        });
      }

      final CarePartnerSnapshot snapshot = CarePartnerSnapshot(
        carePass: carePass,
        clinicPartner: clinicPartner,
        careEvents: careEvents,
        visits: visits,
        entitlements: entitlements,
        programProgress: progressMap,
        preOpdBriefs: briefs,
        expertBookings: expertBookings,
        optionalVaccines: optionalVaccines,
      );
      _cachedSnapshot = snapshot;
      _cachedUid = uid;
      _cachedChildId = resolvedChildId;
      return ApiResultStatus<CarePartnerSnapshot>.data(data: snapshot);
    } catch (e) {
      if (_cachedSnapshot != null &&
          _cachedUid == uid &&
          (_cachedChildId == childId ||
              childId == null ||
              childId.trim().isEmpty)) {
        return ApiResultStatus<CarePartnerSnapshot>.data(
          data: _cachedSnapshot!,
        );
      }
      return ApiResultStatus<CarePartnerSnapshot>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<void> clearPendingPartnerInvite() async {
    await preferences.putString(SharedPreference.pendingPartnerCode, '');
    await preferences.putString(SharedPreference.pendingPartnerClinicName, '');
    await preferences.putString(
      SharedPreference.pendingPartnerClinicLocation,
      '',
    );
    await preferences.putString(SharedPreference.pendingPartnerExpiresAt, '');
  }

  /// Validates and previews a clinic partner code before activating or signing up.
  Future<ApiResultStatus<PartnerCodePreviewResult>> previewPartnerCode({
    required String code,
    bool cachePendingPreview = false,
  }) async {
    final String normalized = normalizeCode(code);
    if (normalized.isEmpty) {
      return ApiResultStatus<PartnerCodePreviewResult>.data(
        data: PartnerCodePreviewResult(
          ok: false,
          reason: 'invalid-code',
          message: AppLocale.trStatic(
            LocaleKeys.enterValidClinicCode,
            'Please enter a valid clinic partner code.',
          ),
        ),
      );
    }
    if (Firebase.apps.isEmpty) {
      return ApiResultStatus<PartnerCodePreviewResult>.data(
        data: PartnerCodePreviewResult(
          ok: false,
          reason: 'unavailable',
          message: AppLocale.trStatic(
            LocaleKeys.previewUnavailableOffline,
            'Preview is unavailable offline.',
          ),
        ),
      );
    }
    try {
      final HttpsCallableResult<dynamic> res = await _functions
          .httpsCallable('previewPartnerCode')
          .call(<String, dynamic>{'code': normalized});
      final Map<String, dynamic> data = Map<String, dynamic>.from(
        res.data as Map,
      );
      final bool ok = data['ok'] == true;
      if (!ok) {
        if (cachePendingPreview) {
          await clearPendingPartnerInvite();
        }
        return ApiResultStatus<PartnerCodePreviewResult>.data(
          data: PartnerCodePreviewResult(
            ok: false,
            code: normalized,
            reason: data['reason']?.toString() ?? 'invalid-code',
            message:
                data['message']?.toString() ??
                AppLocale.trStatic(
                  LocaleKeys.clinicCarePassInvalid,
                  'This clinic Care Pass is invalid or expired.',
                ),
          ),
        );
      }
      final ClinicPartnerModel? clinic = data['clinicPartner'] is Map
          ? ClinicPartnerModel.fromMap(
              Map<String, dynamic>.from(data['clinicPartner'] as Map),
            )
          : null;
      final DateTime? expiresAt = data['previewExpiresAt'] != null
          ? DateTime.tryParse(data['previewExpiresAt'].toString())
          : null;
      final int durationDays =
          (data['sponsoredDurationDays'] as num?)?.toInt() ?? 180;

      if (clinic != null) {
        _clinicCache[clinic.clinicPartnerId] = clinic;
        if (cachePendingPreview) {
          await preferences.putString(
            SharedPreference.pendingPartnerCode,
            normalized,
          );
          await preferences.putString(
            SharedPreference.pendingPartnerClinicName,
            clinic.name,
          );
          await preferences.putString(
            SharedPreference.pendingPartnerClinicLocation,
            clinic.location,
          );
          if (expiresAt != null) {
            await preferences.putString(
              SharedPreference.pendingPartnerExpiresAt,
              expiresAt.toIso8601String(),
            );
          }
        }
      }

      return ApiResultStatus<PartnerCodePreviewResult>.data(
        data: PartnerCodePreviewResult(
          ok: true,
          code: normalized,
          clinicPartner: clinic,
          sponsoredDurationDays: durationDays,
          previewExpiresAt: expiresAt,
        ),
      );
    } catch (e) {
      return ApiResultStatus<PartnerCodePreviewResult>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<ApiResultStatus<RedeemPartnerCodeResult>> redeemPartnerCode({
    required String code,
    String? childId,
    bool linkedAfterDirectSignup = false,
  }) async {
    final String normalized = normalizeCode(code);
    final String uid = _currentUid();
    if (uid.isEmpty) {
      return ApiResultStatus<RedeemPartnerCodeResult>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.signInToActivateCarePass,
            'Please sign in to activate a Care Pass.',
          ),
        ),
      );
    }

    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.partnerCodeSubmitted,
      parameters: <String, Object>{'code_prefix': normalized.takePrefix(5)},
    );

    try {
      final String? resolvedChildId =
          (childId != null && childId.trim().isNotEmpty)
          ? childId.trim()
          : preferences.getChildModel()?.reference?.id;
      final HttpsCallableResult<dynamic> res = await _functions
          .httpsCallable('validateAndRedeemPartnerCode')
          .call(<String, dynamic>{
            'code': normalized,
            if (resolvedChildId != null && resolvedChildId.isNotEmpty)
              'childId': resolvedChildId,
          });
      final Map<String, dynamic> data = Map<String, dynamic>.from(
        res.data as Map,
      );
      final bool ok = data['ok'] == true;
      if (!ok) {
        final String reason = data['reason']?.toString() ?? 'invalid-code';
        final String message =
            data['message']?.toString() ??
            AppLocale.trStatic(
              LocaleKeys.couldNotActivatePartnerCode,
              'Could not activate that partner code.',
            );
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.partnerCodeFailed,
          parameters: <String, Object>{'reason': reason},
        );
        return ApiResultStatus<RedeemPartnerCodeResult>.data(
          data: RedeemPartnerCodeResult(
            ok: false,
            reason: reason,
            message: message,
          ),
        );
      }

      final ClinicPartnerModel? clinic = data['clinicPartner'] is Map
          ? ClinicPartnerModel.fromMap(
              Map<String, dynamic>.from(data['clinicPartner'] as Map),
            )
          : null;
      final CarePassModel? pass = data['carePass'] is Map
          ? CarePassModel.fromMap(
              Map<String, dynamic>.from(data['carePass'] as Map),
              id: uid,
            )
          : null;

      if (clinic != null) {
        _clinicCache[clinic.clinicPartnerId] = clinic;
      }
      final String? activeChildId =
          (childId != null && childId.trim().isNotEmpty)
          ? childId.trim()
          : preferences.getChildModel()?.reference?.id;
      if (activeChildId != null && activeChildId.isNotEmpty) {
        _lastScheduleSyncAt.remove(activeChildId);
      }
      await Future.wait<void>(<Future<void>>[
        AuthRepo.instance.syncUserAndDefaultChild(uId: uid),
        loadSnapshot(
          childId: activeChildId,
          syncCareSchedule: true,
          forceSyncSchedule: true,
        ),
      ]);

      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.partnerCodeActivated,
        parameters: <String, Object>{
          'clinic_partner_id': clinic?.clinicPartnerId ?? '',
        },
      );
      if (linkedAfterDirectSignup) {
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.clinicLinkedAfterDirectSignup,
          parameters: <String, Object>{
            'clinic_partner_id': clinic?.clinicPartnerId ?? '',
          },
        );
      }
      await clearPendingPartnerInvite();

      return ApiResultStatus<RedeemPartnerCodeResult>.data(
        data: RedeemPartnerCodeResult(
          ok: true,
          clinicPartner: clinic,
          carePass: pass,
          message: AppLocale.trStatic(
            LocaleKeys.yourCarePassIsActive,
            'Your Care Pass is active',
          ),
        ),
      );
    } catch (e) {
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.partnerCodeFailed,
        parameters: <String, Object>{'reason': 'network_or_server_error'},
      );
      return ApiResultStatus<RedeemPartnerCodeResult>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<ApiResultStatus<CarePassModel>> activatePersonalCarePass({
    double amount = 499,
    int durationDays = 180,
  }) async {
    final String uid = _currentUid();
    if (uid.isEmpty) {
      return ApiResultStatus<CarePassModel>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.pleaseSignInFirst,
            'Please sign in first.',
          ),
        ),
      );
    }
    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.personalPassClicked,
    );
    try {
      final PaymentCheckoutResult checkout = await _effectivePaymentProvider
          .startCheckout(
            PaymentCheckoutRequest(
              itemId: 'personal_care_pass_$durationDays',
              uid: uid,
              title: AppLocale.trStatic(
                LocaleKeys.personalCarePassLabel,
                'Personal Care Pass',
              ),
              amount: amount,
            ),
          );
      if (!checkout.succeeded) {
        return ApiResultStatus<CarePassModel>.error(
          error: Exception(checkout.message),
        );
      }
      Map<String, dynamic> data;
      if (checkout.gateway != 'stub' &&
          (checkout.signature.isNotEmpty ||
              checkout.purchaseToken.isNotEmpty)) {
        final HttpsCallableResult<dynamic> res = await _functions
            .httpsCallable('verifyPaymentAndActivate')
            .call(<String, dynamic>{
              'itemId': 'personal_care_pass_$durationDays',
              'orderId': checkout.orderId,
              'receiptId': checkout.referenceId,
              'gateway': checkout.gateway,
              'gatewayOrderId': checkout.orderId,
              'gatewayPaymentId': checkout.paymentId.isNotEmpty
                  ? checkout.paymentId
                  : checkout.referenceId,
              'gatewaySignature': checkout.signature,
              'purchaseToken': checkout.purchaseToken,
            });
        data = Map<String, dynamic>.from(res.data as Map);
      } else {
        final HttpsCallableResult<dynamic> res = await _functions
            .httpsCallable('activatePersonalCarePass')
            .call(<String, dynamic>{
              'paymentRef': checkout.referenceId,
              'durationDays': durationDays,
            });
        data = Map<String, dynamic>.from(res.data as Map);
      }
      final CarePassModel pass = CarePassModel.fromMap(
        Map<String, dynamic>.from(data['carePass'] as Map),
        id: uid,
      );
      await Future.wait<void>(<Future<void>>[
        AuthRepo.instance.syncUserAndDefaultChild(uId: uid),
        loadSnapshot(syncCareSchedule: false),
      ]);
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.passRenewed,
        parameters: <String, Object>{'payer': 'personal_pass'},
      );
      return ApiResultStatus<CarePassModel>.data(data: pass);
    } catch (e) {
      return ApiResultStatus<CarePassModel>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<ApiResultStatus<bool>> unlinkClinicPartner() async {
    final String uid = _currentUid();
    if (uid.isEmpty) {
      return ApiResultStatus<bool>.error(
        error: Exception(
          AppLocale.trStatic(LocaleKeys.signInRequired, 'Sign in required.'),
        ),
      );
    }
    try {
      await _functions.httpsCallable('unlinkClinicPartner').call();
      _clinicCache.clear();
      _lastScheduleSyncAt.clear();
      await Future.wait<void>(<Future<void>>[
        AuthRepo.instance.syncUserAndDefaultChild(uId: uid),
        loadSnapshot(syncCareSchedule: false),
      ]);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  Future<ApiResultStatus<bool>> updateCareEventStatus({
    required String childId,
    required String careEventId,
    required CareEventStatus status,
    DateTime? confirmedDate,
    String notes = '',
  }) async {
    try {
      final String statusStr;
      switch (status) {
        case CareEventStatus.upcoming:
          statusStr = 'upcoming';
        case CareEventStatus.dueSoon:
          statusStr = 'due_soon';
        case CareEventStatus.booked:
          statusStr = 'booked';
        case CareEventStatus.completed:
          statusStr = 'completed';
        case CareEventStatus.postponed:
          statusStr = 'postponed';
        case CareEventStatus.unknown:
          statusStr = 'unknown';
      }
      await _functions
          .httpsCallable('updateCareEventStatus')
          .call(<String, dynamic>{
            'childId': childId,
            'careEventId': careEventId,
            'status': statusStr,
            if (confirmedDate != null)
              'confirmedDate': confirmedDate.toIso8601String(),
            'notes': notes,
          });
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  /// Saves or updates a parent-entered clinic visit (upcoming appointment or
  /// past visit note/doctor-suggested follow-up). Explicitly tagged `source: 'parent'`.
  Future<ApiResultStatus<ClinicVisitModel>> saveParentClinicVisit({
    required String childId,
    String visitId = '',
    required String title,
    String visitType = 'opd',
    DateTime? dueAt,
    DateTime? bookedAt,
    DateTime? completedAt,
    DateTime? suggestedNextVisitAt,
    bool clearSuggestedNextVisitAt = false,
    String status = 'completed',
    String doctorAdvice = '',
    String notes = '',
  }) async {
    final String uid = _currentUid();
    if (uid.isEmpty) {
      return ApiResultStatus<ClinicVisitModel>.error(
        error: Exception(
          AppLocale.trStatic(
            LocaleKeys.pleaseSignInFirst,
            'Please sign in first.',
          ),
        ),
      );
    }
    try {
      final String? linkedClinicId =
          _cachedSnapshot?.clinicPartner?.clinicPartnerId;
      final DocumentReference<Map<String, dynamic>> docRef = visitId.isEmpty
          ? _db.collection('clinic_visits').doc()
          : _db.collection('clinic_visits').doc(visitId);

      final ClinicVisitModel visit = ClinicVisitModel(
        visitId: docRef.id,
        familyId: uid,
        childId: childId,
        clinicPartnerId: linkedClinicId,
        visitType: visitType,
        title: title.trim().isEmpty
            ? AppLocale.trStatic(
                LocaleKeys.followUpVisitLabel,
                'Follow-up visit',
              )
            : title.trim(),
        dueAt: dueAt,
        bookedAt: bookedAt,
        completedAt: completedAt,
        suggestedNextVisitAt: clearSuggestedNextVisitAt
            ? null
            : suggestedNextVisitAt,
        status: status,
        source: 'parent',
        notes: notes.trim(),
        doctorAdvice: doctorAdvice.trim(),
      );

      final Map<String, dynamic> payload = visit.toMap();
      if (clearSuggestedNextVisitAt) {
        payload['suggested_next_visit_at'] = FieldValue.delete();
      }
      payload['updated_at'] = FieldValue.serverTimestamp();
      if (visitId.isEmpty) {
        payload['created_at'] = FieldValue.serverTimestamp();
      }
      await docRef.set(payload, SetOptions(merge: true));
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return ApiResultStatus<ClinicVisitModel>.data(data: visit);
    } catch (e) {
      return ApiResultStatus<ClinicVisitModel>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  /// Updates clinic visit attendance/booking separately from per-dose outcomes.
  /// Never auto-marks doses as given when confirming visit attendance.
  Future<ApiResultStatus<bool>> updateCareVisitAndDoses({
    required String childId,
    required String stageId,
    StageVisitStatus? visitStatus,
    DateTime? visitAttendedAt,
    DateTime? confirmedAppointmentAt,
    Map<String, VaccineDoseStatus>? doseUpdates,
    Map<String, DateTime>? doseGivenDates,
    DateTime? clinicConfirmedFollowupAt,
    bool clearFollowupDate = false,
    String notes = '',
    bool clearNotes = false,
  }) async {
    try {
      final List<Map<String, dynamic>> serializedDoses =
          <Map<String, dynamic>>[];
      if (doseUpdates != null) {
        doseUpdates.forEach((String doseId, VaccineDoseStatus status) {
          final DateTime? givenAt = doseGivenDates?[doseId];
          serializedDoses.add(<String, dynamic>{
            'dose_id': doseId,
            'status': ChildCareEventModel.doseStatusToWire(status),
            if (status == VaccineDoseStatus.given && givenAt != null)
              'given_at': givenAt.toIso8601String(),
          });
        });
      }

      await _functions.httpsCallable('updateCareVisitAndDoses').call(
        <String, dynamic>{
          'childId': childId,
          'stageId': stageId,
          if (visitStatus != null)
            'visitStatus': ChildCareEventModel.visitStatusToWire(visitStatus),
          if (visitAttendedAt != null)
            'visitAttendedAt': visitAttendedAt.toIso8601String(),
          if (confirmedAppointmentAt != null)
            'confirmedAppointmentAt': confirmedAppointmentAt.toIso8601String(),
          if (serializedDoses.isNotEmpty) 'doseUpdates': serializedDoses,
          if (clinicConfirmedFollowupAt != null)
            'clinicConfirmedFollowupAt': clinicConfirmedFollowupAt
                .toIso8601String(),
          'clearFollowupDate': clearFollowupDate,
          'notes': notes,
          'clearNotes': clearNotes,
        },
      );
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  /// Adds a manual doctor-recommended optional vaccine (separate from routine schedule).
  Future<ApiResultStatus<OptionalChildVaccineModel>> addOptionalVaccine({
    required String childId,
    required String vaccineName,
    String doctorNote = '',
    bool remindMe = false,
    DateTime? reminderDate,
  }) async {
    final String uid = _currentUid();
    if (uid.isEmpty) {
      return ApiResultStatus<OptionalChildVaccineModel>.error(
        error: Exception(
          AppLocale.trStatic(LocaleKeys.signInRequired, 'Sign in required.'),
        ),
      );
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('optional_child_vaccines')
          .doc();
      final DateTime now = DateTime.now();
      final OptionalChildVaccineModel model = OptionalChildVaccineModel(
        optionalVaccineId: ref.id,
        childId: childId,
        familyId: uid,
        vaccineName: vaccineName.trim(),
        doctorNote: doctorNote.trim(),
        remindMe: remindMe,
        reminderDate: remindMe ? reminderDate : null,
        addedToPreOpd: false,
        createdAt: now,
        updatedAt: now,
      );
      await ref.set(model.toMap());
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return ApiResultStatus<OptionalChildVaccineModel>.data(data: model);
    } catch (e) {
      return ApiResultStatus<OptionalChildVaccineModel>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  /// Updates the optional reminder preference (OFF by default).
  Future<ApiResultStatus<bool>> updateOptionalVaccineReminder({
    required String childId,
    required String optionalVaccineId,
    required bool remindMe,
    DateTime? reminderDate,
  }) async {
    try {
      await _db
          .collection('optional_child_vaccines')
          .doc(optionalVaccineId)
          .set(<String, dynamic>{
            'remind_me': remindMe,
            'reminder_date': remindMe && reminderDate != null
                ? Timestamp.fromDate(reminderDate)
                : null,
            'updated_at': Timestamp.fromDate(DateTime.now()),
          }, SetOptions(merge: true));
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  Future<ApiResultStatus<bool>> markOptionalVaccineAddedToPreOpd({
    required String childId,
    required String optionalVaccineId,
  }) async {
    try {
      await _db
          .collection('optional_child_vaccines')
          .doc(optionalVaccineId)
          .set(<String, dynamic>{
            'added_to_pre_opd': true,
            'updated_at': Timestamp.fromDate(DateTime.now()),
          }, SetOptions(merge: true));
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  Future<ApiResultStatus<bool>> deleteOptionalVaccine({
    required String childId,
    required String optionalVaccineId,
  }) async {
    try {
      await _db
          .collection('optional_child_vaccines')
          .doc(optionalVaccineId)
          .delete();
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  Future<ApiResultStatus<PreOpdBriefModel>> savePreOpdBrief(
    PreOpdBriefModel brief,
  ) async {
    try {
      final DocumentReference<Map<String, dynamic>> docRef =
          brief.briefId.isEmpty
          ? _db.collection('pre_opd_briefs').doc()
          : _db.collection('pre_opd_briefs').doc(brief.briefId);
      final PreOpdBriefModel saved = PreOpdBriefModel(
        briefId: docRef.id,
        familyId: brief.familyId,
        childId: brief.childId,
        clinicPartnerId: brief.clinicPartnerId,
        sleepObservation: brief.sleepObservation,
        feedingRoutineObservation: brief.feedingRoutineObservation,
        topQuestion: brief.topQuestion,
        bullets: brief.bullets,
        summaryText: brief.summaryText,
        visitId: brief.visitId,
        createdAt: brief.createdAt,
      );
      await docRef.set(saved.toMap());
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.preOpdCompleted,
      );
      await loadSnapshot(childId: brief.childId, syncCareSchedule: false);
      return ApiResultStatus<PreOpdBriefModel>.data(data: saved);
    } catch (e) {
      return ApiResultStatus<PreOpdBriefModel>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<ApiResultStatus<ProgramProgressModel>> saveModuleCompletion({
    required String programId,
    required String moduleId,
    required int totalModules,
    bool completed = true,
  }) async {
    final String uid = _currentUid();
    if (uid.isEmpty) {
      return ApiResultStatus<ProgramProgressModel>.error(
        error: Exception(
          AppLocale.trStatic(LocaleKeys.signInRequired, 'Sign in required.'),
        ),
      );
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('program_progress')
          .doc('${uid}_$programId');
      final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();
      final ProgramProgressModel? existing = snap.exists && snap.data() != null
          ? ProgramProgressModel.fromMap(snap.data()!)
          : null;
      final List<String> completedIds = List<String>.from(
        existing?.completedModuleIds ?? <String>[],
      );
      if (completed) {
        if (!completedIds.contains(moduleId)) {
          completedIds.add(moduleId);
        }
      } else {
        completedIds.remove(moduleId);
      }
      final double pct = totalModules <= 0
          ? 0.0
          : (completedIds.length / totalModules).clamp(0.0, 1.0);
      final DateTime now = DateTime.now();
      await ref.set(<String, dynamic>{
        'family_id': uid,
        'program_id': programId,
        'module_id': moduleId,
        'completed_module_ids': completedIds,
        'completion': pct,
        'updated_at': Timestamp.fromDate(now),
      }, SetOptions(merge: true));

      final ProgramProgressModel updated = ProgramProgressModel(
        familyId: uid,
        programId: programId,
        lastModuleId: moduleId,
        completedModuleIds: completedIds,
        completion: pct,
        updatedAt: now,
      );
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.moduleCompleted,
        parameters: <String, Object>{
          'program_id': programId,
          'module_id': moduleId,
        },
      );
      await loadSnapshot(syncCareSchedule: false);
      return ApiResultStatus<ProgramProgressModel>.data(data: updated);
    } catch (e) {
      return ApiResultStatus<ProgramProgressModel>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<ApiResultStatus<ExpertBookingModel>> createExpertBooking({
    required String childId,
    required String specialistId,
    required String specialistName,
    required String category,
    required String language,
    required int durationMinutes,
    required String slotLabel,
    DateTime? slotAt,
    required String bookingUrl,
    required double amount,
    String currency = 'INR',
    String notes = '',
  }) async {
    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.expertBookingStarted,
      parameters: <String, Object>{
        'specialist_id': specialistId,
        'category': category,
      },
    );
    try {
      final String uid = _currentUid();
      final PaymentCheckoutResult payment = await _effectivePaymentProvider
          .startCheckout(
            PaymentCheckoutRequest(
              itemId: specialistId,
              uid: uid,
              title: AppLocale.trStatic(
                LocaleKeys.categoryWithSpecialist,
                '$category with $specialistName',
                namedArgs: <String, String>{
                  'category': category,
                  'specialist': specialistName,
                },
              ),
              amount: amount,
              currency: currency,
              externalCheckoutUrl: bookingUrl,
            ),
          );
      if (!payment.succeeded) {
        return ApiResultStatus<ExpertBookingModel>.error(
          error: Exception(
            payment.message.isNotEmpty
                ? payment.message
                : AppLocale.trStatic(
                    LocaleKeys.paymentNotCompleted,
                    'Payment was not completed.',
                  ),
          ),
        );
      }
      final HttpsCallableResult<dynamic> res = await _functions
          .httpsCallable('createExpertBooking')
          .call(<String, dynamic>{
            'childId': childId,
            'specialistId': specialistId,
            'specialistName': specialistName,
            'category': category,
            'language': language,
            'durationMinutes': durationMinutes,
            'slotLabel': slotLabel,
            if (slotAt != null) 'slotAt': slotAt.toIso8601String(),
            'bookingUrl': bookingUrl,
            'amount': amount,
            'currency': currency,
            'paymentStatus': payment.paymentStatus,
            'paymentRef': payment.referenceId,
            'notes': notes,
          });
      final Map<String, dynamic> data = Map<String, dynamic>.from(
        res.data as Map,
      );
      final Map<String, dynamic> bookingMap = Map<String, dynamic>.from(
        data['booking'] as Map,
      );
      ExpertBookingModel booking = ExpertBookingModel.fromMap(bookingMap);
      if (payment.gateway != 'stub' &&
          (payment.signature.isNotEmpty || payment.purchaseToken.isNotEmpty)) {
        try {
          await _functions
              .httpsCallable('verifyPaymentAndActivate')
              .call(<String, dynamic>{
                'itemId': 'expert_booking',
                'bookingId': booking.bookingId,
                'orderId': payment.orderId,
                'receiptId': payment.referenceId,
                'gateway': payment.gateway,
                'gatewayOrderId': payment.orderId,
                'gatewayPaymentId': payment.paymentId.isNotEmpty
                    ? payment.paymentId
                    : payment.referenceId,
                'gatewaySignature': payment.signature,
                'purchaseToken': payment.purchaseToken,
              });
          bookingMap['payment_status'] = 'paid';
          bookingMap['status'] = 'confirmed';
          booking = ExpertBookingModel.fromMap(bookingMap);
        } catch (_) {
          // Webhook verification can still promote pending booking asynchronously.
        }
      }
      if (booking.paymentStatus == 'paid') {
        await CarePartnerAnalytics.instance.logEvent(
          CarePartnerAnalytics.expertBookingPaid,
          parameters: <String, Object>{
            'booking_id': booking.bookingId,
            'amount': amount,
          },
        );
      }
      if (GuideProfileModel.isValidExternalBookingUrl(bookingUrl)) {
        final Uri? uri = Uri.tryParse(bookingUrl.trim());
        if (uri != null) {
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {}
        }
      }
      await loadSnapshot(childId: childId, syncCareSchedule: false);
      return ApiResultStatus<ExpertBookingModel>.data(data: booking);
    } catch (e) {
      return ApiResultStatus<ExpertBookingModel>.error(
        error: Exception(_formatError(e)),
      );
    }
  }

  Future<ApiResultStatus<bool>> completeExpertBooking({
    required String bookingId,
    required String agreedNonMedicalPlan,
  }) async {
    try {
      await _functions.httpsCallable('completeExpertBooking').call(
        <String, dynamic>{
          'bookingId': bookingId,
          'agreedNonMedicalPlan': agreedNonMedicalPlan,
        },
      );
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.expertBookingCompleted,
        parameters: <String, Object>{'booking_id': bookingId},
      );
      await loadSnapshot(syncCareSchedule: false);
      return const ApiResultStatus<bool>.data(data: true);
    } catch (e) {
      return ApiResultStatus<bool>.error(error: Exception(_formatError(e)));
    }
  }

  Future<bool> launchClinicBooking(ClinicPartnerModel clinic) async {
    final String target = clinic.effectiveBookingUrl;
    await CarePartnerAnalytics.instance.logEvent(
      CarePartnerAnalytics.bookNextOpdClicked,
      parameters: <String, Object>{'clinic_partner_id': clinic.clinicPartnerId},
    );
    if (target.isEmpty) {
      return false;
    }
    if (clinic.isWhatsAppRoute) {
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.clinicWhatsappOpened,
        parameters: <String, Object>{
          'clinic_partner_id': clinic.clinicPartnerId,
        },
      );
    } else {
      await CarePartnerAnalytics.instance.logEvent(
        CarePartnerAnalytics.clinicBookingOpened,
        parameters: <String, Object>{
          'clinic_partner_id': clinic.clinicPartnerId,
        },
      );
    }
    final Uri? uri = Uri.tryParse(target);
    if (uri == null) {
      return false;
    }
    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        return true;
      }
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        return await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

extension on String {
  bool get includesCodeParam => toLowerCase().contains('code=');

  String takePrefix(int count) {
    if (length <= count) {
      return this;
    }
    return substring(0, count);
  }
}
