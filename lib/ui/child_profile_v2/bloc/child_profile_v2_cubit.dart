import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/location_data_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';

import 'child_profile_v2_state.dart';

class ChildProfileV2Cubit extends Cubit<ChildProfileV2State> {
  ChildProfileV2Cubit() : super(const ChildProfileV2State());

  LocationDataModel? _locationData;
  LocationDataModel? get locationData => _locationData;

  static const String childDeletedMessage = 'Child profile deleted';

  bool get isPrimaryParent {
    final UserModel? user = preferences.getUserModel();
    final ChildModel? child = state.childModel ?? preferences.getChildModel();
    if (child == null) return false;
    return FamilyMembershipHelpers.canDeleteChildProfile(
      callerUid: user?.uid ?? '',
      primaryParentUid: child.primaryParentUid,
      parentReferenceIds: child.parentReferenceIds ?? const <String>[],
    );
  }

  /// Id used by delete. Falls back to the signed-in parent's linked child
  /// when the loaded profile has no document reference yet.
  String? get managedChildId {
    final String modelId = state.childModel?.reference?.id.trim() ?? '';
    if (modelId.isNotEmpty) return modelId;
    final UserModel? user = preferences.getUserModel();
    final String defaultId = user?.defaultChild?.id.trim() ?? '';
    if (defaultId.isNotEmpty) return defaultId;
    final List<DocumentReference<Object?>>? children = user?.children;
    if (children != null && children.length == 1) {
      final String onlyId = children.first.id.trim();
      if (onlyId.isNotEmpty) return onlyId;
    }
    return null;
  }

  bool get canDeleteChild {
    final String? childId = managedChildId;
    return isPrimaryParent && childId != null && childId.isNotEmpty;
  }

  void changeProps({
    ChildModel? childModel,
    String? name,
    String? age,
    String? conditions,
    String? dob,
    DateTime? childDob,
    bool? isExpectedDueDate,
    String? concerns,
    String? location,
    bool? isEdited,
    ApiResultStatus? saveStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        childModel: childModel ?? state.childModel,
        name: name ?? state.name,
        age: age ?? state.age,
        conditions: conditions ?? state.conditions,
        dob: dob ?? state.dob,
        childDob: childDob ?? state.childDob,
        isExpectedDueDate: isExpectedDueDate ?? state.isExpectedDueDate,
        concerns: concerns ?? state.concerns,
        location: location ?? state.location,
        isEdited: isEdited ?? state.isEdited,
        saveStatus: saveStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  static String formatDobWithAge(DateTime? dob, String fallbackAge) {
    if (dob == null) {
      return fallbackAge;
    }
    final String datePart = AppLocale.formatDate(dob, 'd MMMM yyyy');
    final int months = AgeUtils.resolvedAgeInMonths(
      dob: dob,
      legacyAgeText: fallbackAge,
    );
    final String agePart = AgeUtils.ageLabelFromMonths(months);
    if (agePart.isEmpty) {
      return datePart;
    }
    return '$datePart · $agePart';
  }

  static String _extractConcernsText(
    ChildModel childModel,
    Map<String, dynamic>? rawData,
  ) {
    if (childModel.concerns != null && childModel.concerns!.isNotEmpty) {
      return childModel.concerns!.join(', ');
    }
    final dynamic rawConcerns = rawData?['concerns'];
    if (rawConcerns is List) {
      return rawConcerns
          .map((e) => e?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
    }
    if (rawConcerns is String && rawConcerns.trim().isNotEmpty) {
      return rawConcerns.trim();
    }
    if ((childModel.primaryConcern ?? '').trim().isNotEmpty) {
      return childModel.primaryConcern!.trim();
    }
    return '';
  }

  void reset() {
    _locationData = null;
    if (isClosed) {
      return;
    }
    emit(const ChildProfileV2State());
  }

  Future<void> init({bool createNew = false}) async {
    final DateTime today = DateTime.now();
    if (createNew) {
      final UserModel? user = preferences.getUserModel();
      _locationData =
          user?.locationData ?? LocationDataModel.tryParse(user?.location);
      changeProps(
        childDob: today,
        dob: formatDobWithAge(today, ''),
        isExpectedDueDate: false,
        location: _locationData?.formatted ?? (user?.location ?? ''),
        isEdited: false,
      );
      return;
    }

    final UserModel? user = preferences.getUserModel();
    final ChildModel? localChild = preferences.getChildModel();

    if (localChild != null) {
      final String initialAge = localChild.childAge ?? user?.childAge ?? '';
      final DateTime initialDob = localChild.effectiveDobOrEdd ?? today;
      final bool isEdd = localChild.isExpectedDueDateOnly;
      _locationData =
          localChild.locationData ??
          user?.locationData ??
          LocationDataModel.tryParse(localChild.location ?? user?.location);
      changeProps(
        childModel: localChild,
        name: localChild.childName ?? user?.childName ?? '',
        age: initialAge,
        childDob: initialDob,
        dob: isEdd
            ? AppLocale.formatDate(initialDob, 'd MMMM yyyy')
            : formatDobWithAge(initialDob, initialAge),
        isExpectedDueDate: isEdd,
        conditions: (localChild.conditions ?? const <String>[]).join(', '),
        concerns: _extractConcernsText(localChild, null),
        location:
            _locationData?.formatted ??
            localChild.location ??
            user?.location ??
            '',
        isEdited: false,
      );
    } else if (user != null) {
      _locationData =
          user.locationData ?? LocationDataModel.tryParse(user.location);
      changeProps(
        name: user.childName ?? '',
        age: user.childAge ?? '',
        childDob: today,
        dob: formatDobWithAge(today, user.childAge ?? ''),
        isExpectedDueDate: false,
        location: _locationData?.formatted ?? user.location ?? '',
        isEdited: false,
      );
    }

    final List<DocumentReference<Object?>?>? userChildren = user?.children;
    final DocumentReference<Object?>? childRef =
        localChild?.reference ??
        user?.defaultChild ??
        ((userChildren != null && userChildren.isNotEmpty)
            ? userChildren.first
            : null);

    if (childRef != null) {
      try {
        final DocumentSnapshot<Object?> doc = await childRef.get();
        final Object? docData = doc.data();
        if (doc.exists && docData is Map<String, dynamic>) {
          final Map<String, dynamic> data = docData;
          final ChildModel childModel = ChildModel.fromJson(
            data,
            doc.reference,
          );
          await preferences.saveDefaultChildModel(childModel);

          final String resolvedAge =
              childModel.childAge ?? user?.childAge ?? '';
          final DateTime resolvedDob = childModel.effectiveDobOrEdd ?? today;
          final bool resolvedIsEdd = childModel.isExpectedDueDateOnly;
          final String conditionsStr = data['conditions'] is List
              ? (data['conditions'] as List)
                    .map((e) => e?.toString() ?? '')
                    .where((s) => s.isNotEmpty)
                    .join(', ')
              : (data['conditions']?.toString() ?? '');
          _locationData =
              childModel.locationData ??
              user?.locationData ??
              LocationDataModel.tryParse(childModel.location ?? user?.location);

          changeProps(
            childModel: childModel,
            name: childModel.childName ?? user?.childName ?? '',
            age: resolvedAge,
            conditions: conditionsStr,
            childDob: resolvedDob,
            dob: resolvedIsEdd
                ? AppLocale.formatDate(resolvedDob, 'd MMMM yyyy')
                : formatDobWithAge(resolvedDob, resolvedAge),
            isExpectedDueDate: resolvedIsEdd,
            concerns: _extractConcernsText(childModel, data),
            location:
                (childModel.location != null &&
                    childModel.location!.trim().isNotEmpty)
                ? childModel.location!
                : (user?.location ?? _locationData?.formatted ?? ''),
            isEdited: false,
          );
        }
      } catch (_) {}
    }
  }

  void updateLocationData(LocationDataModel data) {
    _locationData = data;
    updateField(location: data.formatted);
  }

  void setExpectedDueDateMode(bool isEdd) {
    if (state.isExpectedDueDate == isEdd) {
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime adjustedDate = isEdd
        ? (state.childDob != null && !state.childDob!.isBefore(today)
              ? state.childDob!
              : today.add(const Duration(days: 60)))
        : (state.childDob != null && !state.childDob!.isAfter(today)
              ? state.childDob!
              : today);
    final int months = isEdd
        ? 0
        : AgeUtils.resolvedAgeInMonths(dob: adjustedDate, legacyAgeText: '');
    final String ageLabel = isEdd ? '' : AgeUtils.ageLabelFromMonths(months);
    changeProps(
      isExpectedDueDate: isEdd,
      childDob: adjustedDate,
      age: ageLabel,
      dob: isEdd
          ? AppLocale.formatDate(adjustedDate, 'd MMMM yyyy')
          : formatDobWithAge(adjustedDate, ageLabel),
      isEdited: true,
    );
  }

  void updateField({
    String? name,
    String? age,
    String? conditions,
    String? dob,
    DateTime? childDob,
    bool? isExpectedDueDate,
    String? concerns,
    String? location,
  }) {
    if (location != null && _locationData?.formatted != location) {
      _locationData = LocationDataModel.tryParse(location);
    }
    changeProps(
      name: name ?? state.name,
      age: age ?? state.age,
      conditions: conditions ?? state.conditions,
      dob: dob ?? state.dob,
      childDob: childDob ?? state.childDob,
      isExpectedDueDate: isExpectedDueDate ?? state.isExpectedDueDate,
      concerns: concerns ?? state.concerns,
      location: location ?? state.location,
      isEdited: true,
      saveStatus: const ApiResultStatus.initial(),
    );
  }

  void updateDob(DateTime picked) {
    final bool isEdd = state.isExpectedDueDate;
    final int months = isEdd
        ? 0
        : AgeUtils.resolvedAgeInMonths(dob: picked, legacyAgeText: state.age);
    final String ageLabel = isEdd ? '' : AgeUtils.ageLabelFromMonths(months);
    final String formatted = isEdd
        ? AppLocale.formatDate(picked, 'd MMMM yyyy')
        : formatDobWithAge(picked, ageLabel);
    updateField(childDob: picked, age: ageLabel, dob: formatted);
  }

  Future<void> removeChild() async {
    if (!canDeleteChild) {
      changeProps(
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.onlyPrimaryParentCanDeleteChildError,
              'Only the primary parent can delete this child.',
            ),
          ),
        ),
      );
      return;
    }
    final String childId = managedChildId ?? '';
    changeProps(saveStatus: const ApiResultStatus.loading());
    final ApiResultStatus result = await CoParentRepo.instance.removeChild(
      childId: childId,
    );
    if (result is Error<dynamic>) {
      changeProps(saveStatus: result);
      return;
    }
    changeProps(
      saveStatus: const ApiResultStatus.data(data: childDeletedMessage),
    );
  }

  Future<void> saveProfile() async {
    final String trimmedName = state.name.trim();
    if (trimmedName.isEmpty) {
      changeProps(
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseEnterChildsName,
              "Please enter child's name",
            ),
          ),
        ),
      );
      return;
    }

    if (!isPrimaryParent && state.childModel != null) {
      changeProps(
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.onlyPrimaryParentCanEditIdentityError,
              'Only the primary parent can edit identity fields.',
            ),
          ),
        ),
      );
      return;
    }

    changeProps(saveStatus: const ApiResultStatus.loading());

    try {
      final UserModel? user = preferences.getUserModel();
      final ChildModel? child = state.childModel;
      final DateTime? selectedDate = state.childDob ?? child?.effectiveDobOrEdd;
      final bool isEdd = state.isExpectedDueDate;
      final int ageInMonths = isEdd
          ? 0
          : AgeUtils.resolvedAgeInMonths(
              dob: selectedDate,
              legacyAgeText: state.age,
            );
      final String computedAge = isEdd
          ? ''
          : (ageInMonths > 0
                ? AgeUtils.ageLabelFromMonths(ageInMonths)
                : state.age);
      final LocationDataModel? resolvedLoc =
          _locationData ?? LocationDataModel.tryParse(state.location);

      final List<String> concernsList = state.concerns
          .split(',')
          .map((String e) => e.trim())
          .where((String e) => e.isNotEmpty)
          .toList();

      final DocumentReference<Object?>? childRef =
          child?.reference ?? user?.defaultChild;

      if (childRef != null) {
        final Map<String, dynamic> updatePayload = <String, dynamic>{
          'child_name': trimmedName,
          'child_age': computedAge,
          'concerns': concernsList,
          'primary_concern': concernsList.isNotEmpty
              ? concernsList.first
              : null,
          'location': resolvedLoc?.toJson() ?? state.location.trim(),
          if (resolvedLoc != null) 'location_data': resolvedLoc.toJson(),
        };
        if (selectedDate != null) {
          if (isEdd) {
            updatePayload['expected_due_date'] = Timestamp.fromDate(
              selectedDate,
            );
            updatePayload['child_dob'] = null;
          } else {
            updatePayload['child_dob'] = Timestamp.fromDate(selectedDate);
            updatePayload['expected_due_date'] = null;
          }
        }
        updatePayload['conditions'] = state.conditions.trim().isNotEmpty
            ? state.conditions
                  .split(',')
                  .map((String e) => e.trim())
                  .where((String e) => e.isNotEmpty)
                  .toList()
            : <String>[];

        await childRef.update(updatePayload);

        final String? userUid = user?.uid;
        DocumentSnapshot<Object?>? doc;
        await Future.wait<void>(<Future<void>>[
          if (userUid != null && userUid.isNotEmpty)
            AuthRepo.instance
                .syncUserAndDefaultChild(uId: userUid)
                .then((_) {}),
          childRef.get().then((DocumentSnapshot<Object?> snap) {
            doc = snap;
          }),
        ]);
        final Object? docData = doc?.data();
        if (doc != null && doc!.exists && docData is Map<String, dynamic>) {
          final ChildModel newChild = ChildModel.fromJson(
            docData,
            doc!.reference,
          );
          await preferences.saveDefaultChildModel(newChild);
          await CarePartnerRepo.instance.loadSnapshot(
            childId: childRef.id,
            syncCareSchedule: true,
            forceSyncSchedule: true,
          );
          changeProps(
            childModel: newChild,
            name: trimmedName,
            age: computedAge,
            childDob: selectedDate,
            dob: isEdd && selectedDate != null
                ? AppLocale.formatDate(selectedDate, 'd MMMM yyyy')
                : formatDobWithAge(selectedDate, computedAge),
            isEdited: false,
            saveStatus: ApiResultStatus.data(
              data: AppLocale.trStatic(
                LocaleKeys.profileSavedSuccessfully,
                'Profile saved successfully',
              ),
            ),
          );
          return;
        }
      } else {
        final Map<String, dynamic> createRequest = <String, dynamic>{
          'child_name': trimmedName,
          'child_age': computedAge,
          'relationship_to_child': user?.relationshipToChild ?? 'Parent',
          'concerns': concernsList,
          'primary_concern': concernsList.isNotEmpty
              ? concernsList.first
              : null,
          'location': resolvedLoc?.toJson() ?? state.location.trim(),
          if (resolvedLoc != null) 'location_data': resolvedLoc.toJson(),
        };
        if (selectedDate != null) {
          if (isEdd) {
            createRequest['expected_due_date'] = Timestamp.fromDate(
              selectedDate,
            );
          } else {
            createRequest['child_dob'] = Timestamp.fromDate(selectedDate);
          }
        }
        final ApiResultStatus<UserModel> result = await AuthRepo.instance
            .addChild(request: createRequest);
        if (result is Data<UserModel>) {
          final ChildModel? newChild = preferences.getChildModel();
          if (newChild?.reference?.id != null) {
            await CarePartnerRepo.instance.loadSnapshot(
              childId: newChild!.reference!.id,
              syncCareSchedule: true,
              forceSyncSchedule: true,
            );
          }
          changeProps(
            childModel: newChild,
            name: trimmedName,
            age: computedAge,
            childDob: selectedDate,
            dob: isEdd && selectedDate != null
                ? AppLocale.formatDate(selectedDate, 'd MMMM yyyy')
                : formatDobWithAge(selectedDate, computedAge),
            isEdited: false,
            saveStatus: ApiResultStatus.data(
              data: AppLocale.trStatic(
                LocaleKeys.profileSavedSuccessfully,
                'Profile saved successfully',
              ),
            ),
          );
          return;
        }
      }

      changeProps(
        isEdited: false,
        saveStatus: ApiResultStatus.data(
          data: AppLocale.trStatic(
            LocaleKeys.profileSavedSuccessfully,
            'Profile saved successfully',
          ),
        ),
      );
    } catch (e) {
      changeProps(
        saveStatus: ApiResultStatus.error(error: Exception(e.toString())),
      );
    }
  }
}
