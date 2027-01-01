import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/age_utils.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/care_partner_analytics.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/location_data_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/family_membership_helpers.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/child_repo.dart';

import '../../../../model/api_result_status.dart';
import 'onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit() : super(const OnboardingState());

  LocationDataModel? _locationData;
  LocationDataModel? get locationData => _locationData;
  bool _addAnotherChild = false;
  bool _skipChildSetup = false;
  bool _editConcerns = false;

  /// True when this account already cares for a child, so onboarding
  /// keeps the three parent pages and does not create another child.
  bool get skipChildSetup => _skipChildSetup;

  void reset() {
    _addAnotherChild = false;
    _skipChildSetup = false;
    _editConcerns = false;
    _locationData = null;
    if (isClosed) {
      return;
    }
    emit(const OnboardingState());
  }

  /// Opens only the concerns step so a saved child can be edited
  /// without restarting onboarding or writing the onboarding draft.
  void beginEditConcerns(List<String> concerns) {
    _addAnotherChild = false;
    _skipChildSetup = false;
    _editConcerns = true;
    final List<String> selected = concerns
        .map((String concern) => concern.trim())
        .where((String concern) => concern.isNotEmpty)
        .toList();
    if (isClosed) {
      return;
    }
    emit(
      OnboardingState(
        currentPage: 1,
        concerns: selected,
        primaryConcern: selected.isNotEmpty ? selected.first : '',
        isMoreThanOneSelected: true,
      ),
    );
  }

  void _refreshSkipChildSetup(UserModel? user) {
    _skipChildSetup = FamilyMembershipHelpers.shouldSkipChildOnboardingPages(
      hasDefaultChild: user?.defaultChild != null,
      hasChildren: user?.children?.isNotEmpty ?? false,
    );
  }

  /// Refreshes linked-child state (e.g. after accepting a co-parent code mid-onboarding)
  /// so step 2 ("About your child") is skipped without creating a duplicate child.
  void refreshLinkedChildState({
    UserModel? userOverride,
    bool? hasLinkedChildOverride,
  }) {
    if (_addAnotherChild || _editConcerns || isClosed) {
      return;
    }
    if (hasLinkedChildOverride != null) {
      _skipChildSetup = hasLinkedChildOverride;
    } else {
      final UserModel? user = userOverride ?? preferences.getUserModel();
      _refreshSkipChildSetup(user);
    }
    final int nextTotal = _skipChildSetup ? 1 : 2;
    final int nextPage = state.currentPage.clamp(0, nextTotal - 1);
    changeProps(totalPages: nextTotal, currentPage: nextPage);
  }

  /// Child-only flow for a parent who already finished onboarding.
  /// Starts on the little-one page and does not touch the onboarding draft.
  void beginAddAnotherChild() {
    _addAnotherChild = true;
    _skipChildSetup = false;
    _editConcerns = false;
    final UserModel? user = preferences.getUserModel();
    _locationData =
        user?.locationData ?? LocationDataModel.tryParse(user?.location);
    if (isClosed) {
      return;
    }
    emit(
      OnboardingState(
        currentPage: 1,
        totalPages: 1,
        parentName: user?.parentName ?? '',
        parentRole: user?.relationshipToChild ?? '',
        preferredLanguage: (user?.preferredLanguage ?? '').isNotEmpty
            ? user!.preferredLanguage!
            : AppLocale.savedCanonicalLanguage(),
        location: _locationData?.formatted ?? (user?.location ?? ''),
      ),
    );
  }

  void init() {
    _addAnotherChild = false;
    _editConcerns = false;
    final UserModel? user = preferences.getUserModel();
    _refreshSkipChildSetup(user);
    final String? parentName = user?.parentName?.trim();
    final String initialParentName =
        (parentName != null && parentName.isNotEmpty) ? parentName : '';
    final String savedLanguage = AppLocale.savedCanonicalLanguage();
    _locationData = user?.locationData;

    final Map<String, dynamic>? draft = preferences.getOnboardingDraft(
      uid: user?.uid,
    );
    if (draft != null) {
      final String? draftUid = draft['uid'] as String?;
      if (draftUid != null && user?.uid != null && draftUid != user!.uid) {
        preferences.clearOnboardingDraft(uid: user.uid);
        reset();
        _refreshSkipChildSetup(user);
        return;
      }

      int savedPage = (draft['currentPage'] as num?)?.toInt() ?? 0;
      if (_skipChildSetup && savedPage > 0) {
        savedPage = 0;
      }
      final String? savedDob = draft['dateOfBirth'] as String?;
      DateTime? dob;
      if (draft['childDob'] != null) {
        try {
          dob = DateTime.parse(draft['childDob'] as String);
        } catch (_) {}
      }

      if (draft['location_data'] != null) {
        try {
          _locationData = LocationDataModel.fromJson(
            Map<String, dynamic>.from(draft['location_data'] as Map),
          );
        } catch (_) {}
      } else if (draft['location'] != null) {
        _locationData = LocationDataModel.tryParse(draft['location']);
      }

      final String draftLanguage =
          (draft['preferredLanguage'] as String?)?.trim() ?? '';

      if (isClosed) {
        return;
      }
      emit(
        OnboardingState(
          currentPage: savedPage,
          totalPages: _skipChildSetup ? 1 : 2,
          parentName: (draft['parentName'] as String?) ?? initialParentName,
          parentRole: (draft['parentRole'] as String?) ?? '',
          preferredLanguage: draftLanguage.isNotEmpty
              ? draftLanguage
              : savedLanguage,
          location: (draft['location'] as String?) ?? (user?.location ?? ''),
          primaryConcern: (draft['primaryConcern'] as String?) ?? '',
          concerns:
              (draft['concerns'] as List<dynamic>?)?.cast<String>() ??
              <String>[],
          isMoreThanOneSelected:
              (draft['isMoreThanOneSelected'] as bool?) ?? false,
          successGoal: (draft['successGoal'] as String?) ?? '',
          childName: (draft['childName'] as String?) ?? '',
          dateOfBirth: savedDob ?? '',
          childDob: dob,
          isExpectedDueDate: (draft['isExpectedDueDate'] as bool?) ?? false,
          childGender: (draft['childGender'] as String?) ?? '',
          usualWakeTime: (draft['usualWakeTime'] as String?) ?? '',
          usualBedtime: (draft['usualBedtime'] as String?) ?? '',
          usualNaps: (draft['usualNaps'] as num?)?.toInt() ?? 1,
          nightWakings: (draft['nightWakings'] as String?) ?? '',
          difficultTimes:
              (draft['difficultTimes'] as List<dynamic>?)?.cast<String>() ??
              <String>[],
          possibleTriggers:
              (draft['possibleTriggers'] as List<dynamic>?)?.cast<String>() ??
              <String>[],
        ),
      );
      return;
    }

    if (isClosed) {
      return;
    }
    emit(
      OnboardingState(
        totalPages: _skipChildSetup ? 1 : 2,
        parentName: initialParentName,
        preferredLanguage: savedLanguage,
        location: user?.location ?? '',
        childDob: null,
        dateOfBirth: '',
      ),
    );
  }

  void changeProps({
    int? currentPage,
    int? totalPages,
    String? parentName,
    String? parentNameError,
    String? locationError,
    String? childNameError,
    String? dateOfBirthError,
    String? usualWakeTimeError,
    String? usualBedtimeError,
    String? parentRole,
    String? parentRoleError,
    String? preferredLanguage,
    String? preferredLanguageError,
    String? location,
    String? primaryConcern,
    List<String>? concerns,
    String? concernsError,
    bool? isMoreThanOneSelected,
    String? successGoal,
    String? successGoalError,
    String? childPhotoPath,
    String? childName,
    String? dateOfBirth,
    DateTime? childDob,
    bool clearChildDob = false,
    bool? isExpectedDueDate,
    String? childGender,
    String? childGenderError,
    String? usualWakeTime,
    String? usualBedtime,
    int? usualNaps,
    String? nightWakings,
    String? nightWakingsError,
    List<String>? difficultTimes,
    String? difficultTimesError,
    List<String>? possibleTriggers,
    String? possibleTriggersError,
    String? activeTimeField,
    bool? isSubmitting,
    ApiResultStatus? completeStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        currentPage: currentPage ?? state.currentPage,
        totalPages: totalPages ?? state.totalPages,
        parentName: parentName ?? state.parentName,
        parentNameError: parentNameError ?? state.parentNameError,
        locationError: locationError ?? state.locationError,
        childNameError: childNameError ?? state.childNameError,
        dateOfBirthError: dateOfBirthError ?? state.dateOfBirthError,
        usualWakeTimeError: usualWakeTimeError ?? state.usualWakeTimeError,
        usualBedtimeError: usualBedtimeError ?? state.usualBedtimeError,
        parentRole: parentRole ?? state.parentRole,
        parentRoleError: parentRoleError ?? state.parentRoleError,
        preferredLanguage: preferredLanguage ?? state.preferredLanguage,
        preferredLanguageError:
            preferredLanguageError ?? state.preferredLanguageError,
        location: location ?? state.location,
        primaryConcern: primaryConcern ?? state.primaryConcern,
        concerns: concerns ?? state.concerns,
        concernsError: concernsError ?? state.concernsError,
        isMoreThanOneSelected:
            isMoreThanOneSelected ?? state.isMoreThanOneSelected,
        successGoal: successGoal ?? state.successGoal,
        successGoalError: successGoalError ?? state.successGoalError,
        childPhotoPath: childPhotoPath ?? state.childPhotoPath,
        childName: childName ?? state.childName,
        dateOfBirth: dateOfBirth ?? state.dateOfBirth,
        childDob: clearChildDob ? null : (childDob ?? state.childDob),
        isExpectedDueDate: isExpectedDueDate ?? state.isExpectedDueDate,
        childGender: childGender ?? state.childGender,
        childGenderError: childGenderError ?? state.childGenderError,
        usualWakeTime: usualWakeTime ?? state.usualWakeTime,
        usualBedtime: usualBedtime ?? state.usualBedtime,
        usualNaps: usualNaps ?? state.usualNaps,
        nightWakings: nightWakings ?? state.nightWakings,
        nightWakingsError: nightWakingsError ?? state.nightWakingsError,
        difficultTimes: difficultTimes ?? state.difficultTimes,
        difficultTimesError: difficultTimesError ?? state.difficultTimesError,
        possibleTriggers: possibleTriggers ?? state.possibleTriggers,
        possibleTriggersError:
            possibleTriggersError ?? state.possibleTriggersError,
        activeTimeField: activeTimeField ?? state.activeTimeField,
        isSubmitting: isSubmitting ?? state.isSubmitting,
        completeStatus: completeStatus ?? const ApiResultStatus.initial(),
      ),
    );
    _persistDraft(state);
  }

  void _persistDraft(OnboardingState next) {
    if (_addAnotherChild || _editConcerns || next.completeStatus is Data) {
      return;
    }
    final UserModel? user = preferences.getUserModel();
    final String? uid = user?.uid;
    preferences.saveOnboardingDraft(<String, dynamic>{
      'uid': uid,
      'currentPage': next.currentPage,
      'parentName': next.parentName,
      'parentRole': next.parentRole,
      'preferredLanguage': next.preferredLanguage,
      'location': next.location,
      if (_locationData != null) 'location_data': _locationData!.toJson(),
      'primaryConcern': next.primaryConcern,
      'concerns': next.concerns,
      'isMoreThanOneSelected': next.isMoreThanOneSelected,
      'successGoal': next.successGoal,
      'childName': next.childName,
      'dateOfBirth': next.dateOfBirth,
      'childDob': next.childDob?.toIso8601String(),
      'isExpectedDueDate': next.isExpectedDueDate,
      'childGender': next.childGender,
      'usualWakeTime': next.usualWakeTime,
      'usualBedtime': next.usualBedtime,
      'usualNaps': next.usualNaps,
      'nightWakings': next.nightWakings,
      'difficultTimes': next.difficultTimes,
      'possibleTriggers': next.possibleTriggers,
    }, uid: uid);
  }

  bool validateCurrentPage() {
    bool isValid = true;

    // Reset errors first
    changeProps(
      parentNameError: "",
      parentRoleError: "",
      preferredLanguageError: "",
      locationError: "",
      concernsError: "",
      successGoalError: "",
      childNameError: "",
      dateOfBirthError: "",
      childGenderError: "",
      usualWakeTimeError: "",
      usualBedtimeError: "",
      nightWakingsError: "",
      difficultTimesError: "",
      possibleTriggersError: "",
    );

    switch (state.currentPage) {
      case 0:
        if (_editConcerns) {
          if (state.concerns.isEmpty) {
            changeProps(
              concernsError: AppLocale.trStatic(
                LocaleKeys.selectAtLeastOneConcern,
                "Please select at least one concern",
              ),
            );
            isValid = false;
          }
          break;
        }
        if (state.parentName.trim().isEmpty) {
          changeProps(
            parentNameError: AppLocale.trStatic(
              LocaleKeys.pleaseEnterYourName,
              "Please enter your name",
            ),
          );
          isValid = false;
        }
        if (state.parentRole.isEmpty) {
          changeProps(
            parentRoleError: AppLocale.trStatic(
              LocaleKeys.pleaseSelectRelationship,
              "Please select your relationship",
            ),
          );
          isValid = false;
        }
        break;
      case 1:
      case 3:
        if (_editConcerns) {
          if (state.concerns.isEmpty) {
            changeProps(
              concernsError: AppLocale.trStatic(
                LocaleKeys.selectAtLeastOneConcern,
                "Please select at least one concern",
              ),
            );
            isValid = false;
          }
          break;
        }
        if (state.childName.trim().isEmpty) {
          changeProps(
            childNameError: AppLocale.trStatic(
              LocaleKeys.pleaseEnterChildsName,
              "Please enter child's name",
            ),
          );
          isValid = false;
        }
        if (state.dateOfBirth.isEmpty || state.childDob == null) {
          changeProps(
            dateOfBirthError: state.isExpectedDueDate
                ? AppLocale.trStatic(
                    LocaleKeys.pleaseSelectExpectedDueDate,
                    "Please select expected due date",
                  )
                : AppLocale.trStatic(
                    LocaleKeys.pleaseSelectDateOfBirth,
                    "Please select date of birth",
                  ),
          );
          isValid = false;
        } else {
          final DateTime now = DateTime.now();
          final DateTime today = DateTime(now.year, now.month, now.day);
          final DateTime selectedDay = DateTime(
            state.childDob!.year,
            state.childDob!.month,
            state.childDob!.day,
          );
          if (!state.isExpectedDueDate && selectedDay.isAfter(today)) {
            changeProps(
              dateOfBirthError: AppLocale.trStatic(
                LocaleKeys.dobCannotBeInFuture,
                "Date of birth cannot be in the future",
              ),
            );
            isValid = false;
          } else if (state.isExpectedDueDate && selectedDay.isBefore(today)) {
            changeProps(
              dateOfBirthError: AppLocale.trStatic(
                LocaleKeys.dueDateMustBeTodayOrFuture,
                "Expected due date should be today or in the future",
              ),
            );
            isValid = false;
          }
        }
        break;
    }

    return isValid;
  }

  void onPageChanged(int index) {
    changeProps(currentPage: index);
  }

  void updateParentName(String name) {
    changeProps(parentName: name, parentNameError: "");
  }

  void selectParentRole(String role) {
    changeProps(parentRole: role, parentRoleError: "");
  }

  void selectPreferredLanguage(String language) {
    changeProps(preferredLanguage: language, preferredLanguageError: "");
  }

  void updateLocation(String location) {
    _locationData = LocationDataModel.tryParse(location);
    changeProps(location: location, locationError: "");
  }

  void updateLocationData(LocationDataModel data) {
    _locationData = data;
    changeProps(location: data.formatted, locationError: "");
  }

  void selectConcern(String concern) {
    if (state.isMoreThanOneSelected) {
      final List<String> updated = List<String>.from(state.concerns);
      if (updated.contains(concern)) {
        updated.remove(concern);
      } else {
        updated.add(concern);
      }
      changeProps(
        concerns: updated,
        primaryConcern: updated.isNotEmpty ? updated.first : '',
        concernsError: "",
      );
    } else {
      changeProps(
        primaryConcern: concern,
        concerns: <String>[concern],
        concernsError: "",
      );
    }
  }

  void toggleMoreThanOne() {
    final bool updated = !state.isMoreThanOneSelected;
    if (!updated) {
      final List<String> single = state.concerns.isNotEmpty
          ? <String>[state.concerns.first]
          : const <String>[];
      changeProps(
        isMoreThanOneSelected: false,
        concerns: single,
        primaryConcern: single.isNotEmpty ? single.first : '',
        concernsError: "",
      );
    } else {
      changeProps(isMoreThanOneSelected: true, concernsError: "");
    }
  }

  void selectSuccessGoal(String goal) {
    changeProps(successGoal: goal, successGoalError: "");
  }

  void updateChildPhoto(String path) {
    changeProps(childPhotoPath: path);
  }

  void updateChildName(String name) {
    changeProps(childName: name, childNameError: "");
  }

  void setExpectedDueDateMode(bool isEdd) {
    if (state.isExpectedDueDate == isEdd) {
      return;
    }
    changeProps(
      isExpectedDueDate: isEdd,
      dateOfBirth: '',
      clearChildDob: true,
      dateOfBirthError: '',
    );
  }

  void updateChildDob({required String formattedDate, required DateTime dob}) {
    changeProps(
      dateOfBirth: formattedDate,
      childDob: dob,
      dateOfBirthError: "",
    );
  }

  void selectChildGender(String gender) {
    final String next = state.childGender == gender ? '' : gender;
    changeProps(childGender: next, childGenderError: "");
  }

  void setActiveTimeField(String field) {
    changeProps(activeTimeField: field);
  }

  void updateWakeTime(String time) {
    changeProps(
      usualWakeTime: time,
      usualWakeTimeError: "",
      activeTimeField: 'wake',
    );
  }

  void updateBedtime(String time) {
    changeProps(
      usualBedtime: time,
      usualBedtimeError: "",
      activeTimeField: 'bed',
    );
  }

  void updateUsualNaps(int delta) {
    final int updated = (state.usualNaps + delta).clamp(0, 10);
    changeProps(usualNaps: updated);
  }

  void selectNightWakings(String option) {
    changeProps(nightWakings: option, nightWakingsError: "");
  }

  void toggleDifficultTime(String time) {
    final List<String> updated = List<String>.from(state.difficultTimes);
    if (updated.contains(time)) {
      updated.remove(time);
    } else {
      updated.add(time);
    }
    changeProps(difficultTimes: updated, difficultTimesError: "");
  }

  void togglePossibleTrigger(String trigger) {
    final List<String> updated = List<String>.from(state.possibleTriggers);
    if (updated.contains(trigger)) {
      updated.remove(trigger);
    } else {
      updated.add(trigger);
    }
    changeProps(possibleTriggers: updated, possibleTriggersError: "");
  }

  Future<void> addAnotherChild() async {
    changeProps(
      isSubmitting: true,
      completeStatus: const ApiResultStatus.loading(),
    );
    try {
      final UserModel? user = preferences.getUserModel();
      if (user == null || user.uid == null) {
        throw Exception(
          AppLocale.trStatic(
            LocaleKeys.userNotFoundLoginAgain,
            'User not found. Please log in again.',
          ),
        );
      }

      final int ageInMonths = AgeUtils.resolvedAgeInMonths(
        dob: state.childDob,
        legacyAgeText: '',
      );
      final String computedChildAge = AgeUtils.ageLabelFromMonths(ageInMonths);
      final LocationDataModel? resolvedLoc =
          _locationData ?? LocationDataModel.tryParse(state.location);
      ChildModel childModel = _buildChildModel(
        user: user,
        computedChildAge: computedChildAge,
        resolvedLoc: resolvedLoc,
      );

      String? uploadedPhotoUrl;
      if (state.childPhotoPath.trim().isNotEmpty) {
        final File photoFile = File(state.childPhotoPath.trim());
        if (photoFile.existsSync()) {
          final ApiResultStatus uploadRes = await ChildRepo.instance
              .uploadFileToFirebaseStorage(
                file: photoFile,
                referenceId: user.uid,
              );
          if (uploadRes is Data && uploadRes.data != null) {
            final String candidate = uploadRes.data.toString().trim();
            if (candidate.isNotEmpty) {
              uploadedPhotoUrl = candidate;
            }
          }
        }
      }
      if (uploadedPhotoUrl != null) {
        childModel = childModel.copyWith(documents: <String>[uploadedPhotoUrl]);
      }
      final Map<String, dynamic> childRequest = childModel.toJson();
      if (uploadedPhotoUrl != null) {
        childRequest['photo_url'] = uploadedPhotoUrl;
      }

      final ApiResultStatus<UserModel> result = await AuthRepo.instance
          .addChild(request: childRequest);
      if (result is Error<UserModel>) {
        changeProps(isSubmitting: false, completeStatus: result);
        return;
      }

      if (result is Data<UserModel>) {
        final String newChildId = result.data.defaultChild?.id ?? '';
        unawaited(
          CarePartnerRepo.instance.loadSnapshot(
            childId: newChildId.isNotEmpty ? newChildId : null,
            syncCareSchedule: true,
            forceSyncSchedule: true,
          ),
        );
      }

      if (isClosed) {
        return;
      }
      emit(
        const OnboardingState(completeStatus: ApiResultStatus.data(data: true)),
      );
    } catch (e) {
      changeProps(
        isSubmitting: false,
        completeStatus: ApiResultStatus.error(error: Exception(e.toString())),
      );
    }
  }

  ChildModel _buildChildModel({
    required UserModel user,
    required String computedChildAge,
    required LocationDataModel? resolvedLoc,
    DocumentReference<Object?>? reference,
  }) {
    return ChildModel(
      childName: state.childName.trim().isNotEmpty
          ? state.childName.trim()
          : null,
      childDob: state.isExpectedDueDate ? null : state.childDob,
      expectedDueDate: state.isExpectedDueDate ? state.childDob : null,
      childAge: computedChildAge.isNotEmpty ? computedChildAge : null,
      childGender: state.childGender.isNotEmpty ? state.childGender : null,
      relationshipToChild: state.parentRole.isNotEmpty
          ? state.parentRole
          : user.relationshipToChild,
      parentReferenceIds: <String>[user.uid!],
      primaryParentUid: user.uid,
      reference: reference,
      concerns: state.concerns,
      primaryConcern: state.primaryConcern.isNotEmpty
          ? state.primaryConcern
          : (state.concerns.isNotEmpty ? state.concerns.first : null),
      successGoal: state.successGoal.isNotEmpty ? state.successGoal : null,
      usualWakeTime: state.usualWakeTime.isNotEmpty
          ? state.usualWakeTime
          : null,
      usualBedtime: state.usualBedtime.isNotEmpty ? state.usualBedtime : null,
      usualNaps: state.usualNaps.toString(),
      nightWakings: state.nightWakings.isNotEmpty ? state.nightWakings : null,
      difficultTimes: state.difficultTimes,
      possibleTriggers: state.possibleTriggers,
      location: state.location.isNotEmpty ? state.location : null,
      locationData: resolvedLoc,
    );
  }

  Future<void> _finishOnboardingForLinkedChild({
    required UserModel user,
    required LocationDataModel? resolvedLoc,
  }) async {
    final String primaryConcern = state.primaryConcern.isNotEmpty
        ? state.primaryConcern
        : (state.concerns.isNotEmpty ? state.concerns.first : '');
    final String resolvedLanguage = state.preferredLanguage.trim().isNotEmpty
        ? state.preferredLanguage.trim()
        : AppLocale.savedCanonicalLanguage();
    final Map<String, dynamic> userUpdate = <String, dynamic>{
      'parent_name': state.parentName.trim(),
      'relationship_to_child': state.parentRole,
      'preferred_language': resolvedLanguage,
      if (resolvedLoc != null || state.location.trim().isNotEmpty)
        'location': resolvedLoc?.toJson() ?? state.location.trim(),
      if (resolvedLoc != null) 'location_data': resolvedLoc.toJson(),
      if (state.concerns.isNotEmpty) 'concerns': state.concerns,
      if (primaryConcern.isNotEmpty) 'primary_concern': primaryConcern,
      if (state.successGoal.isNotEmpty) 'success_goal': state.successGoal,
      'is_onboarding_completed': true,
    };
    final ApiResultStatus updateResult = await AuthRepo.instance
        .updateUserToFireStore(uId: user.uid, request: userUpdate);
    if (updateResult is Error) {
      changeProps(isSubmitting: false, completeStatus: updateResult);
      return;
    }

    await AuthRepo.instance.syncUserAndDefaultChild(uId: user.uid!);
    await preferences.clearOnboardingDraft(uid: user.uid);
    _locationData = null;
    _skipChildSetup = false;
    if (isClosed) {
      return;
    }
    emit(
      const OnboardingState(completeStatus: ApiResultStatus.data(data: true)),
    );
  }

  Future<void> completeOnboarding() async {
    changeProps(
      isSubmitting: true,
      completeStatus: const ApiResultStatus.loading(),
    );
    try {
      final UserModel? user = preferences.getUserModel();
      if (user == null || user.uid == null) {
        throw Exception(
          AppLocale.trStatic(
            LocaleKeys.userNotFoundLoginAgain,
            'User not found. Please log in again.',
          ),
        );
      }

      final LocationDataModel? resolvedLoc =
          _locationData ?? LocationDataModel.tryParse(state.location);

      if (_skipChildSetup) {
        await _finishOnboardingForLinkedChild(
          user: user,
          resolvedLoc: resolvedLoc,
        );
        return;
      }

      final FirebaseFirestore firestore = FirebaseFirestore.instance;
      final int ageInMonths = AgeUtils.resolvedAgeInMonths(
        dob: state.childDob,
        legacyAgeText: '',
      );
      final String computedChildAge = AgeUtils.ageLabelFromMonths(ageInMonths);

      // 1. Create Child Document with full onboarding details
      final DocumentReference<Map<String, dynamic>> childDoc = firestore
          .collection('children')
          .doc();
      final ChildModel childModel = _buildChildModel(
        user: user,
        computedChildAge: computedChildAge,
        resolvedLoc: resolvedLoc,
        reference: childDoc,
      );
      String? uploadedPhotoUrl;
      if (state.childPhotoPath.trim().isNotEmpty) {
        final File photoFile = File(state.childPhotoPath.trim());
        if (photoFile.existsSync()) {
          final ApiResultStatus uploadRes = await ChildRepo.instance
              .uploadFileToFirebaseStorage(
                file: photoFile,
                referenceId: user.uid,
              );
          if (uploadRes is Data && uploadRes.data is String) {
            final String url = (uploadRes.data as String).trim();
            if (url.isNotEmpty) {
              uploadedPhotoUrl = url;
            }
          }
        }
      }

      final Map<String, dynamic> childJson = childModel.toJson();
      childJson['primary_parent_uid'] = user.uid!;
      if (uploadedPhotoUrl != null) {
        childJson['documents'] = <String>[uploadedPhotoUrl];
        childJson['photo_url'] = uploadedPhotoUrl;
      }
      await childDoc.set(childJson);

      // 2. Update User Document — arrayUnion so existing shared children stay linked
      final String resolvedLanguage = state.preferredLanguage.trim().isNotEmpty
          ? state.preferredLanguage.trim()
          : AppLocale.savedCanonicalLanguage();
      final Map<String, dynamic> userUpdate = <String, dynamic>{
        'parent_name': state.parentName.trim(),
        'relationship_to_child': state.parentRole,
        'preferred_language': resolvedLanguage,
        if (resolvedLoc != null || state.location.trim().isNotEmpty)
          'location': resolvedLoc?.toJson() ?? state.location.trim(),
        if (resolvedLoc != null) 'location_data': resolvedLoc.toJson(),
        'children': FieldValue.arrayUnion(<DocumentReference>[childDoc]),
        'is_onboarding_completed': true,
      };
      if (FamilyMembershipHelpers.shouldSetDefaultChildOnOnboarding(
        hasExistingDefaultChild: user.defaultChild != null,
      )) {
        userUpdate['default_child'] = childDoc;
      }

      final ApiResultStatus updateUserResult = await AuthRepo.instance
          .updateUserToFireStore(uId: user.uid, request: userUpdate);
      if (updateUserResult is Error) {
        changeProps(isSubmitting: false, completeStatus: updateUserResult);
        return;
      }

      // 3. Sync User & Child models into local SharedPreferences cleanly
      final ChildModel savedChild = uploadedPhotoUrl != null
          ? childModel.copyWith(documents: <String>[uploadedPhotoUrl])
          : childModel;
      await Future.wait<void>(<Future<void>>[
        AuthRepo.instance.syncUserAndDefaultChild(uId: user.uid!).then((_) {}),
        preferences.clearOnboardingDraft(uid: user.uid),
      ]);
      await preferences.saveDefaultChildModel(savedChild);
      await preferences.saveChildModel(savedChild);
      unawaited(
        CarePartnerAnalytics.instance.markAccountActivated(
          entrySource: (user.clinicPartnerId?.trim().isNotEmpty ?? false)
              ? 'clinic_invite'
              : 'direct',
        ),
      );
      unawaited(
        CarePartnerRepo.instance.loadSnapshot(
          childId: childDoc.id,
          syncCareSchedule: true,
          forceSyncSchedule: true,
        ),
      );

      _locationData = null;
      if (isClosed) {
        return;
      }
      emit(
        const OnboardingState(completeStatus: ApiResultStatus.data(data: true)),
      );
    } catch (e) {
      changeProps(
        isSubmitting: false,
        completeStatus: ApiResultStatus.error(error: Exception(e.toString())),
      );
    }
  }
}
