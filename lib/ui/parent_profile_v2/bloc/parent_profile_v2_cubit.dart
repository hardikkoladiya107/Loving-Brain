import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/location_data_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';

import 'parent_profile_v2_state.dart';

class ParentProfileV2Cubit extends Cubit<ParentProfileV2State> {
  ParentProfileV2Cubit() : super(const ParentProfileV2State());

  LocationDataModel? _locationData;
  LocationDataModel? get locationData => _locationData;

  void changeProps({
    UserModel? user,
    String? name,
    String? nameError,
    bool? isEdited,
    String? relationship,
    String? dob,
    String? gender,
    String? language,
    String? location,
    ApiResultStatus? saveStatus,
    ApiResultStatus? logoutStatus,
    ApiResultStatus? deleteAccountStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        user: user ?? state.user,
        name: name ?? state.name,
        nameError: nameError ?? state.nameError,
        isEdited: isEdited ?? state.isEdited,
        relationship: relationship ?? state.relationship,
        dob: dob ?? state.dob,
        gender: gender ?? state.gender,
        language: language ?? state.language,
        location: location ?? state.location,
        saveStatus: saveStatus ?? ApiResultStatus.initial(),
        logoutStatus: logoutStatus ?? ApiResultStatus.initial(),
        deleteAccountStatus: deleteAccountStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  void reset() {
    _locationData = null;
    if (isClosed) {
      return;
    }
    emit(const ParentProfileV2State());
  }

  Future<void> init() async {
    UserModel? user = preferences.getUserModel();
    final ChildModel? child = preferences.getChildModel();
    if (user == null) {
      try {
        final String? fbUid = FirebaseAuth.instance.currentUser?.uid;
        if (fbUid != null && fbUid.isNotEmpty) {
          user = await AuthRepo.instance.getUserFromUid(uId: fbUid);
          if (user != null) {
            await preferences.saveUserModel(user);
          }
        }
        if (user == null && FirebaseAuth.instance.currentUser != null) {
          final User fbUser = FirebaseAuth.instance.currentUser!;
          user = UserModel(
            uid: fbUser.uid,
            email: fbUser.email,
            displayName:
                fbUser.displayName ??
                AppLocale.trStatic(LocaleKeys.roleParent, 'Parent'),
          );
          await preferences.saveUserModel(user);
        }
      } catch (_) {
        // Firebase not initialized in unit/widget test environments
      }
    }
    if (user != null) {
      _applyFromUser(user, child);
      final String? uid = user.uid;
      if (uid != null && uid.isNotEmpty) {
        final UserModel? freshUser = await AuthRepo.instance.getUserFromUid(
          uId: uid,
        );
        if (freshUser != null) {
          await preferences.saveUserModel(freshUser);
          _applyFromUser(freshUser, child);
        }
      }
    }
  }

  void _applyFromUser(UserModel user, ChildModel? child) {
    String dobStr = '';
    if (user.parentDateOfBirth != null) {
      dobStr = DateFormat('yyyy-MM-dd').format(user.parentDateOfBirth!);
    }
    _locationData =
        user.locationData ?? LocationDataModel.tryParse(user.location);

    String resolvedName = user.parentName?.trim() ?? '';
    if (resolvedName.isEmpty) {
      final String disp = user.displayName?.trim() ?? '';
      final String emailPrefix =
          user.email?.split('@').first.trim().toLowerCase() ?? '';
      if (disp.isNotEmpty &&
          !disp.contains('@') &&
          disp.toLowerCase() != emailPrefix) {
        resolvedName = disp;
      }
    }

    changeProps(
      user: user,
      name: resolvedName,
      nameError: '',
      isEdited: false,
      relationship:
          user.relationshipToChild ?? child?.relationshipToChild ?? '',
      gender: user.parentGender ?? '',
      language: AppLocale.isSupported(user.preferredLanguage)
          ? AppLocale.optionFor(user.preferredLanguage).canonicalName
          : AppLocale.savedCanonicalLanguage(),
      location: _locationData?.formatted ?? user.location ?? '',
      dob: dobStr,
    );
  }

  void updateLocationData(LocationDataModel data) {
    _locationData = data;
    updateField(location: data.formatted);
  }

  void updateField({
    String? name,
    String? relationship,
    String? dob,
    String? gender,
    String? language,
    String? location,
  }) {
    if (location != null && _locationData?.formatted != location) {
      _locationData = LocationDataModel.tryParse(location);
    }
    final String nextName = name ?? state.name;
    changeProps(
      name: nextName,
      nameError: nextName.trim().isNotEmpty ? '' : state.nameError,
      isEdited: true,
      relationship: relationship ?? state.relationship,
      dob: dob ?? state.dob,
      gender: gender ?? state.gender,
      language: language ?? state.language,
      location: location ?? state.location,
      saveStatus: const ApiResultStatus.initial(),
    );
  }

  Future<void> persistLanguageImmediate(String language) async {
    updateField(language: language);
    final UserModel? user = state.user ?? preferences.getUserModel();
    if (user == null || user.uid == null || user.uid!.isEmpty) {
      return;
    }
    final String normalized = language.trim();
    await preferences.saveUserModel(
      user.copyWith(preferredLanguage: normalized),
    );
    try {
      await AuthRepo.instance.updateUserToFireStore(
        uId: user.uid,
        request: <String, dynamic>{'preferred_language': normalized},
      );
    } catch (_) {}
  }

  Future<void> saveProfile() async {
    final String trimmedName = state.name.trim();
    if (trimmedName.isEmpty) {
      final String err = AppLocale.trStatic(
        LocaleKeys.pleaseEnterYourName,
        'Please enter your name',
      );
      changeProps(
        nameError: err,
        saveStatus: ApiResultStatus.error(error: Exception(err)),
      );
      return;
    }

    final UserModel? user = state.user ?? preferences.getUserModel();
    if (user == null || user.uid == null) {
      changeProps(
        saveStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.userNotLoggedIn,
              'User not logged in',
            ),
          ),
        ),
      );
      return;
    }

    changeProps(saveStatus: const ApiResultStatus.loading());

    try {
      final LocationDataModel? resolvedLoc =
          _locationData ?? LocationDataModel.tryParse(state.location);
      final Map<String, dynamic> userUpdate = <String, dynamic>{
        'parent_name': trimmedName,
        'relationship_to_child': state.relationship.trim(),
        'parent_gender': state.gender.trim(),
        'preferred_language': state.language.trim(),
        'location': resolvedLoc?.toJson() ?? state.location.trim(),
        if (resolvedLoc != null) 'location_data': resolvedLoc.toJson(),
      };

      if (state.dob.isNotEmpty) {
        try {
          final DateTime parsedDate = DateFormat('yyyy-MM-dd').parse(state.dob);
          userUpdate['parent_date_of_birth'] = Timestamp.fromDate(parsedDate);
        } catch (_) {}
      }

      final ApiResultStatus result = await AuthRepo.instance
          .updateUserToFireStore(uId: user.uid, request: userUpdate);

      if (result is Data) {
        final String? userUid = user.uid;
        final UserModel? newModel = (userUid != null && userUid.isNotEmpty)
            ? await AuthRepo.instance.syncUserAndDefaultChild(uId: userUid)
            : null;
        changeProps(
          user: newModel ?? user,
          isEdited: false,
          nameError: '',
          saveStatus: ApiResultStatus.data(
            data: AppLocale.trStatic(
              LocaleKeys.profileSavedSuccessfully,
              "Profile saved successfully",
            ),
          ),
        );
      } else {
        changeProps(
          saveStatus: ApiResultStatus.error(
            error: Exception(
              AppLocale.trStatic(
                LocaleKeys.failedToSaveProfile,
                "Failed to save profile",
              ),
            ),
          ),
        );
      }
    } catch (e) {
      changeProps(
        saveStatus: ApiResultStatus.error(error: Exception(e.toString())),
      );
    }
  }

  Future<void> logout() async {
    changeProps(logoutStatus: const ApiResultStatus.loading());
    await AuthRepo.instance.logout();
    changeProps(logoutStatus: const ApiResultStatus.data(data: ''));
  }

  Future<void> deleteAccount() async {
    changeProps(deleteAccountStatus: const ApiResultStatus.loading());
    final ApiResultStatus status = await AuthRepo.instance.deleteAccount();
    changeProps(deleteAccountStatus: status);
  }
}
