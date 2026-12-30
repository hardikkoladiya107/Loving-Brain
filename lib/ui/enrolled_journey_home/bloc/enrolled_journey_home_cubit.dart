import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/content/programs_catalog.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/calm_audio_helper.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/model/care_partner_models.dart';
import 'package:loving_brain/model/mentorship_models.dart';
import 'package:loving_brain/model/pending_local_update_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/care_partner_repo.dart';
import 'package:loving_brain/repo/mentorship_repo.dart';
import 'package:loving_brain/repo/offline_sync_repo.dart';
import 'package:loving_brain/repo/today_log_repo.dart';

import 'enrolled_journey_home_state.dart';

/// Cubit managing Enrolled Sleep Reset Journey and Care Pass catalog programs (Screen 49).
class EnrolledJourneyHomeCubit extends Cubit<EnrolledJourneyHomeState> {
  EnrolledJourneyHomeCubit() : super(const EnrolledJourneyHomeState());

  String _selectedProgramId = '';
  String _activeChildId = '';
  AudioPlayer? _audioPlayer;
  StreamSubscription<void>? _playerCompleteSub;
  File? _calmAudioFile;

  void reset() {
    _selectedProgramId = '';
    _activeChildId = '';
    unawaited(_stopAudioSafely());
    if (isClosed) {
      return;
    }
    emit(const EnrolledJourneyHomeState());
  }

  Future<void> _stopAudioSafely() async {
    try {
      await _audioPlayer?.stop();
    } catch (_) {}
  }

  Future<void> init({String? childId}) async {
    if (_selectedProgramId.isNotEmpty) {
      await openCatalogProgram(programId: _selectedProgramId, childId: childId);
      return;
    }

    final bool canViewPlans = TodayLogRepo.instance
        .canCurrentCaregiverViewPlans();
    if (!canViewPlans) {
      changeProps(
        isLoading: false,
        canViewPlans: false,
        clearCatalogProgram: true,
        clearProgram: true,
        isEnrolled: false,
        fetchStatus: const ApiResultStatus.data(data: null),
      );
      return;
    }

    changeProps(
      isLoading: true,
      canViewPlans: true,
      fetchStatus: const ApiResultStatus.loading(),
    );

    final String resolvedId =
        childId ?? preferences.getChildModel()?.reference?.id ?? '';
    _activeChildId = resolvedId;

    if (resolvedId.isEmpty) {
      changeProps(
        isLoading: false,
        clearProgram: true,
        isEnrolled: false,
        fetchStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.pleaseSelectChildFirst,
              'Please select a child profile first.',
            ),
          ),
        ),
      );
      return;
    }

    final ApiResultStatus<EnrolledProgramModel?> res = await MentorshipRepo
        .instance
        .getEnrolledProgram(resolvedId);

    if (res is Data<EnrolledProgramModel?>) {
      changeProps(
        isLoading: false,
        program: res.data,
        clearProgram: res.data == null,
        clearCatalogProgram: true,
        isEnrolled: res.data != null,
        fetchStatus: res,
      );
    } else {
      changeProps(
        isLoading: false,
        clearProgram: true,
        clearCatalogProgram: true,
        isEnrolled: false,
        fetchStatus: res,
      );
    }
  }

  /// Loads a structured Care Pass program syllabus ([programId]) and saved progress.
  Future<void> openCatalogProgram({
    required String programId,
    String? childId,
  }) async {
    final String cleanId = programId.trim();
    _selectedProgramId = cleanId;
    final bool canViewPlans = TodayLogRepo.instance
        .canCurrentCaregiverViewPlans();
    if (!canViewPlans) {
      changeProps(
        isLoading: false,
        programId: cleanId,
        canViewPlans: false,
        clearCatalogProgram: true,
        fetchStatus: const ApiResultStatus.data(data: null),
      );
      return;
    }

    final ProgramCatalogItem? catalog = ProgramsCatalog.byId(cleanId);
    if (catalog == null) {
      _selectedProgramId = '';
      await init(childId: childId);
      return;
    }

    changeProps(
      isLoading: true,
      programId: cleanId,
      canViewPlans: true,
      catalogProgram: catalog,
      fetchStatus: const ApiResultStatus.loading(),
    );

    final String resolvedChildId =
        childId ?? preferences.getChildModel()?.reference?.id ?? '';
    _activeChildId = resolvedChildId;

    CarePartnerSnapshot? snapshot = CarePartnerRepo.instance.cachedSnapshotFor(
      childId: resolvedChildId,
    );
    if (snapshot == null) {
      final ApiResultStatus<CarePartnerSnapshot> snapRes = await CarePartnerRepo
          .instance
          .loadSnapshot(childId: resolvedChildId, syncCareSchedule: false);
      if (snapRes is Data<CarePartnerSnapshot>) {
        snapshot = snapRes.data;
      }
    }

    final bool hasFullAccess =
        snapshot?.carePass.hasFullProgramAccess() == true ||
        snapshot?.entitlements[cleanId]?.fullAccess == true;
    final ProgramProgressModel? progress = snapshot?.programProgress[cleanId];

    changeProps(
      isLoading: false,
      programId: cleanId,
      catalogProgram: catalog,
      catalogProgress: progress,
      clearCatalogProgress: progress == null,
      hasFullAccess: hasFullAccess,
      fetchStatus: const ApiResultStatus.data(data: null),
    );
  }

  /// Toggles and persists completion of a structured [moduleId] in Care Pass catalog programs.
  Future<void> toggleCatalogModuleCompleted(String moduleId) async {
    final ProgramCatalogItem? catalog = state.catalogProgram;
    if (catalog == null || !state.canViewPlans) {
      return;
    }

    final ProgramModuleItem? module = catalog.modules
        .where((ProgramModuleItem m) => m.moduleId == moduleId)
        .firstOrNull;
    if (module == null || (!module.isFreePreview && !state.hasFullAccess)) {
      return;
    }

    final String uid = (preferences.getUserModel()?.uid ?? '').trim();
    final List<String> nextCompleted = List<String>.from(
      state.catalogProgress?.completedModuleIds ?? const <String>[],
    );
    final bool markCompleted = !nextCompleted.contains(moduleId);
    if (markCompleted) {
      nextCompleted.add(moduleId);
    } else {
      nextCompleted.remove(moduleId);
    }
    final int totalModules = catalog.modules.length;
    final double pct = totalModules <= 0
        ? 0.0
        : (nextCompleted.length / totalModules).clamp(0.0, 1.0);

    final ProgramProgressModel optimistic = ProgramProgressModel(
      familyId: state.catalogProgress?.familyId ?? uid,
      programId: catalog.programId,
      lastModuleId: moduleId,
      completedModuleIds: nextCompleted,
      completion: pct,
      updatedAt: DateTime.now(),
    );
    changeProps(catalogProgress: optimistic);

    final ApiResultStatus<ProgramProgressModel> res = await CarePartnerRepo
        .instance
        .saveModuleCompletion(
          programId: catalog.programId,
          moduleId: moduleId,
          totalModules: totalModules,
          completed: markCompleted,
        );
    if (res is Data<ProgramProgressModel>) {
      changeProps(catalogProgress: res.data);
    } else if (uid.isNotEmpty) {
      await OfflineSyncRepo.instance.queuePendingUpdate(
        PendingLocalUpdateModel.create(
          clientUpdateId: 'program_progress_${uid}_${catalog.programId}',
          updateType: 'program_progress',
          payload: <String, dynamic>{
            'family_id': uid,
            'program_id': catalog.programId,
            'module_id': moduleId,
            'completed_module_ids': nextCompleted,
            'completion': pct,
          },
        ),
      );
    }
  }

  /// Plays or pauses the enrolled recorded module calming audio track.
  Future<void> toggleAudioPlayback() async {
    try {
      _audioPlayer ??= AudioPlayer();
      _playerCompleteSub ??= _audioPlayer!.onPlayerComplete.listen((void _) {
        if (!isClosed) {
          changeProps(isPlayingAudio: false);
        }
      });

      if (state.isPlayingAudio) {
        await _audioPlayer!.pause();
        changeProps(isPlayingAudio: false);
        return;
      }

      _calmAudioFile ??= await CalmAudioHelper.ensureCalmAudioFile();
      await _audioPlayer!.play(DeviceFileSource(_calmAudioFile!.path));
      changeProps(isPlayingAudio: true);
    } catch (_) {
      changeProps(
        isPlayingAudio: false,
        fetchStatus: ApiResultStatus.error(
          error: Exception(
            AppLocale.trStatic(
              LocaleKeys.couldNotPlayAudioFile,
              'Could not play audio file.',
            ),
          ),
        ),
      );
    }
  }

  void changeProps({
    bool? isLoading,
    String? programId,
    ProgramCatalogItem? catalogProgram,
    bool clearCatalogProgram = false,
    ProgramProgressModel? catalogProgress,
    bool clearCatalogProgress = false,
    bool? canViewPlans,
    bool? hasFullAccess,
    bool? isPlayingAudio,
    EnrolledProgramModel? program,
    bool clearProgram = false,
    bool? isEnrolled,
    ApiResultStatus? fetchStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: isLoading ?? state.isLoading,
        programId: programId ?? state.programId,
        catalogProgram: clearCatalogProgram
            ? null
            : (catalogProgram ?? state.catalogProgram),
        catalogProgress: clearCatalogProgress
            ? null
            : (catalogProgress ?? state.catalogProgress),
        canViewPlans: canViewPlans ?? state.canViewPlans,
        hasFullAccess: hasFullAccess ?? state.hasFullAccess,
        isPlayingAudio: isPlayingAudio ?? state.isPlayingAudio,
        program: clearProgram ? null : (program ?? state.program),
        isEnrolled: isEnrolled ?? state.isEnrolled,
        fetchStatus: fetchStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> toggleModuleCompleted() async {
    if (state.program == null) return;
    final EnrolledProgramModel updated = state.program!.copyWith(
      isModuleCompleted: !state.program!.isModuleCompleted,
    );
    changeProps(program: updated);
    final String resolvedChildId = _activeChildId.isNotEmpty
        ? _activeChildId
        : (preferences.getChildModel()?.reference?.id ?? '');
    if (resolvedChildId.isNotEmpty) {
      await MentorshipRepo.instance.setEnrolledModuleCompleted(
        childId: resolvedChildId,
        updated: updated,
      );
    }
  }

  @override
  Future<void> close() async {
    await _playerCompleteSub?.cancel();
    await _audioPlayer?.dispose();
    return super.close();
  }
}
