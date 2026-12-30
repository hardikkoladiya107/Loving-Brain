import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/essential_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/child_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'child_essentials_state.dart';

/// Cubit managing Child Essentials (Screen 53).
/// Conforms to AGENTS.md Rule 4.2.
class ChildEssentialsCubit extends Cubit<ChildEssentialsState> {
  ChildEssentialsCubit() : super(const ChildEssentialsState());

  void reset() {
    if (isClosed) return;
    emit(const ChildEssentialsState());
  }

  bool get canViewEssentials =>
      TodayLogRepo.instance.canCurrentCaregiverViewChildEssentials();

  static List<String> _decodeEssentialList(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return <String>[];
    }
    if (trimmed.startsWith('[')) {
      try {
        final dynamic decoded = jsonDecode(trimmed);
        if (decoded is List) {
          return decoded
              .map((dynamic e) => e.toString().trim())
              .where((String s) => s.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }
    return trimmed
        .split(',')
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList();
  }

  void init() {
    final ChildModel? child = preferences.getChildModel();
    final String cName =
        (child?.childName != null && child!.childName!.trim().isNotEmpty)
        ? child.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    List<String> allergies = <String>[];
    List<String> medications = <String>[];
    List<String> emergencyContacts = <String>[];
    String pediatrician = '';

    if (canViewEssentials && child?.essentials != null) {
      for (final EssentialNote note in child!.essentials!) {
        final String t = (note.title ?? '').trim().toLowerCase();
        final String d = (note.description ?? '').trim();
        if (d.isNotEmpty) {
          if (t == 'allergies' || t == 'allergy') {
            allergies.addAll(_decodeEssentialList(d));
          } else if (t == 'medications' || t == 'medication') {
            medications.addAll(_decodeEssentialList(d));
          } else if (t == 'emergency contacts' ||
              t == 'emergency_contacts' ||
              t == 'emergency contact') {
            emergencyContacts.addAll(_decodeEssentialList(d));
          } else if (t == 'pediatrician') {
            pediatrician = d;
          }
        }
      }
    }

    allergies = allergies.toSet().toList();
    medications = medications.toSet().toList();
    emergencyContacts = emergencyContacts.toSet().toList();

    changeProps(
      childName: cName,
      allergies: allergies,
      medications: medications,
      emergencyContacts: emergencyContacts,
      pediatrician: pediatrician,
      fetchStatus: const ApiResultStatus.data(data: null),
    );
  }

  void changeProps({
    bool? isLoading,
    String? childName,
    List<String>? allergies,
    List<String>? medications,
    List<String>? emergencyContacts,
    String? pediatrician,
    ApiResultStatus? fetchStatus,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        childName: childName ?? state.childName,
        allergies: allergies ?? state.allergies,
        medications: medications ?? state.medications,
        emergencyContacts: emergencyContacts ?? state.emergencyContacts,
        pediatrician: pediatrician ?? state.pediatrician,
        fetchStatus: fetchStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  void addAllergy(String item) {
    if (!canViewEssentials) return;
    final String trimmed = item.trim();
    if (trimmed.isEmpty) return;
    if (state.allergies.any(
      (String s) => s.toLowerCase() == trimmed.toLowerCase(),
    )) {
      return;
    }
    final List<String> list = List<String>.from(state.allergies)..add(trimmed);
    changeProps(allergies: list);
    _persistEssentials(allergies: list, medications: state.medications);
  }

  void removeAllergy(int index) {
    if (!canViewEssentials) return;
    if (index < 0 || index >= state.allergies.length) return;
    final List<String> list = List<String>.from(state.allergies)
      ..removeAt(index);
    changeProps(allergies: list);
    _persistEssentials(allergies: list, medications: state.medications);
  }

  void updateAllergy(int index, String newName) {
    if (!canViewEssentials) return;
    final String trimmed = newName.trim();
    if (trimmed.isEmpty || index < 0 || index >= state.allergies.length) return;
    final List<String> list = List<String>.from(state.allergies);
    list[index] = trimmed;
    changeProps(allergies: list);
    _persistEssentials(allergies: list, medications: state.medications);
  }

  void addMedication(String item) {
    if (!canViewEssentials) return;
    final String trimmed = item.trim();
    if (trimmed.isEmpty) return;
    if (state.medications.any(
      (String s) => s.toLowerCase() == trimmed.toLowerCase(),
    )) {
      return;
    }
    final List<String> list = List<String>.from(state.medications)
      ..add(trimmed);
    changeProps(medications: list);
    _persistEssentials(allergies: state.allergies, medications: list);
  }

  void updateMedication(int index, String newName) {
    if (!canViewEssentials) return;
    final String trimmed = newName.trim();
    if (trimmed.isEmpty || index < 0 || index >= state.medications.length) {
      return;
    }
    final List<String> list = List<String>.from(state.medications);
    list[index] = trimmed;
    changeProps(medications: list);
    _persistEssentials(allergies: state.allergies, medications: list);
  }

  void removeMedication(int index) {
    if (!canViewEssentials) return;
    if (index < 0 || index >= state.medications.length) return;
    final List<String> list = List<String>.from(state.medications)
      ..removeAt(index);
    changeProps(medications: list);
    _persistEssentials(allergies: state.allergies, medications: list);
  }

  void addEmergencyContact(String item) {
    if (!canViewEssentials) return;
    final String trimmed = item.trim();
    if (trimmed.isEmpty) return;
    if (state.emergencyContacts.any(
      (String s) => s.toLowerCase() == trimmed.toLowerCase(),
    )) {
      return;
    }
    final List<String> list = List<String>.from(state.emergencyContacts)
      ..add(trimmed);
    changeProps(emergencyContacts: list);
    _persistEssentials(
      allergies: state.allergies,
      medications: state.medications,
      emergencyContacts: list,
      pediatrician: state.pediatrician,
    );
  }

  void removeEmergencyContact(int index) {
    if (!canViewEssentials) return;
    if (index < 0 || index >= state.emergencyContacts.length) return;
    final List<String> list = List<String>.from(state.emergencyContacts)
      ..removeAt(index);
    changeProps(emergencyContacts: list);
    _persistEssentials(
      allergies: state.allergies,
      medications: state.medications,
      emergencyContacts: list,
      pediatrician: state.pediatrician,
    );
  }

  void setPediatrician(String value) {
    if (!canViewEssentials) return;
    final String trimmed = value.trim();
    changeProps(pediatrician: trimmed);
    _persistEssentials(
      allergies: state.allergies,
      medications: state.medications,
      emergencyContacts: state.emergencyContacts,
      pediatrician: trimmed,
    );
  }

  Future<void> _persistEssentials({
    required List<String> allergies,
    required List<String> medications,
    List<String>? emergencyContacts,
    String? pediatrician,
  }) async {
    if (!canViewEssentials) return;
    try {
      final ChildModel? currentChild = preferences.getChildModel();
      if (currentChild == null) return;

      final List<String> resolvedContacts =
          emergencyContacts ?? state.emergencyContacts;
      final String resolvedPediatrician = (pediatrician ?? state.pediatrician)
          .trim();

      final List<EssentialNote> newEssentials = <EssentialNote>[];
      if (allergies.isNotEmpty) {
        newEssentials.add(
          EssentialNote(title: 'Allergies', description: jsonEncode(allergies)),
        );
      }
      if (medications.isNotEmpty) {
        newEssentials.add(
          EssentialNote(
            title: 'Medications',
            description: jsonEncode(medications),
          ),
        );
      }
      if (resolvedContacts.isNotEmpty) {
        newEssentials.add(
          EssentialNote(
            title: 'Emergency contacts',
            description: jsonEncode(resolvedContacts),
          ),
        );
      }
      if (resolvedPediatrician.isNotEmpty) {
        newEssentials.add(
          EssentialNote(
            title: 'Pediatrician',
            description: resolvedPediatrician,
          ),
        );
      }
      if (currentChild.essentials != null) {
        for (final EssentialNote note in currentChild.essentials!) {
          final String t = (note.title ?? '').trim().toLowerCase();
          if (t != 'allergies' &&
              t != 'allergy' &&
              t != 'medications' &&
              t != 'medication' &&
              t != 'emergency contacts' &&
              t != 'emergency_contacts' &&
              t != 'emergency contact' &&
              t != 'pediatrician') {
            newEssentials.add(note);
          }
        }
      }

      final ChildModel updatedChild = currentChild.copyWith(
        essentials: newEssentials,
      );
      await preferences.saveChildModel(updatedChild);

      final String childId = currentChild.reference?.id ?? '';
      if (childId.isNotEmpty) {
        final ApiResultStatus res = await ChildRepo.instance.updateEssentials(
          documentReference: childId,
          request: <String, dynamic>{
            'essentials': newEssentials
                .map((EssentialNote e) => e.toJson())
                .toList(),
          },
        );
        if (res is Error) {
          changeProps(fetchStatus: res);
        }
      }
    } catch (e) {
      changeProps(
        fetchStatus: ApiResultStatus.error(error: Exception(e.toString())),
      );
    }
  }
}
