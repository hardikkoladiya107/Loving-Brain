import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/api_result_status.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';

import 'invite_respond_state.dart';

class InviteRespondCubit extends Cubit<InviteRespondState> {
  InviteRespondCubit() : super(const InviteRespondState());

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const InviteRespondState());
  }

  void init({required String invitationId}) {
    if (isClosed) {
      return;
    }
    final String normalized = CoParentInvitationHelpers.normalizeInviteCodeOrId(
      invitationId,
    );
    emit(InviteRespondState(invitationId: normalized));
    loadPreview();
  }

  void changeProps({
    String? invitationId,
    String? fromParentName,
    String? childNames,
    String? invitedEmailMasked,
    String? role,
    String? status,
    String? previewError,
    bool? isLoadingPreview,
    ApiResultStatus? previewStatus,
    ApiResultStatus? actionStatus,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        invitationId: invitationId ?? state.invitationId,
        fromParentName: fromParentName ?? state.fromParentName,
        childNames: childNames ?? state.childNames,
        invitedEmailMasked: invitedEmailMasked ?? state.invitedEmailMasked,
        role: role ?? state.role,
        status: status ?? state.status,
        previewError: previewError ?? state.previewError,
        isLoadingPreview: isLoadingPreview ?? state.isLoadingPreview,
        previewStatus: previewStatus ?? ApiResultStatus.initial(),
        actionStatus: actionStatus ?? ApiResultStatus.initial(),
      ),
    );
  }

  Future<void> loadPreview() async {
    final String id = state.invitationId.trim();
    if (id.isEmpty) {
      final String missingMsg = AppLocale.trStatic(
        LocaleKeys.missingInvitationIdError,
        'Missing invitation id',
      );
      changeProps(
        isLoadingPreview: false,
        previewError: missingMsg,
        previewStatus: ApiResultStatus.error(error: Exception(missingMsg)),
      );
      return;
    }
    changeProps(
      isLoadingPreview: true,
      previewError: '',
      previewStatus: const ApiResultStatus.loading(),
    );
    final ApiResultStatus result = await CoParentRepo.instance
        .getInvitationPreview(invitationId: id);
    result.whenOrNull(
      data: (dynamic data) {
        if (data is Map) {
          final String status = data['status']?.toString() ?? '';
          final String expiresAt = data['expiresAt']?.toString() ?? '';
          if (CoParentInvitationHelpers.isInvitationClosed(
            status: status,
            expiresAt: expiresAt,
          )) {
            final String expiredMsg = AppLocale.trStatic(
              LocaleKeys.deepLinkInvitationInvalid,
              'This invitation link is invalid or has expired.',
            );
            changeProps(
              isLoadingPreview: false,
              status: status,
              previewError: expiredMsg,
              previewStatus: ApiResultStatus.error(
                error: Exception(expiredMsg),
              ),
            );
            return;
          }
          final List<dynamic> names = data['childNames'] is List
              ? data['childNames'] as List<dynamic>
              : <dynamic>[];
          changeProps(
            isLoadingPreview: false,
            previewError: '',
            fromParentName: data['fromParentName']?.toString() ?? '',
            childNames: names.map((dynamic e) => e.toString()).join(' & '),
            invitedEmailMasked: data['invitedEmailMasked']?.toString() ?? '',
            role:
                data['role']?.toString() ??
                AppLocale.trStatic(LocaleKeys.roleCoParent, 'Co-Parent'),
            status: data['status']?.toString() ?? '',
            previewStatus: result,
          );
        } else {
          final String invalidMsg = AppLocale.trStatic(
            LocaleKeys.invalidInvitationPreviewError,
            'Invalid invitation preview',
          );
          changeProps(
            isLoadingPreview: false,
            previewError: invalidMsg,
            previewStatus: ApiResultStatus.error(error: Exception(invalidMsg)),
          );
        }
      },
      error: (Exception err) {
        final String errMsg = err
            .toString()
            .replaceAll('Exception: ', '')
            .trim();
        changeProps(
          isLoadingPreview: false,
          previewError: errMsg,
          previewStatus: ApiResultStatus.error(error: err),
        );
      },
    );
  }

  Future<void> accept() async {
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus result = await CoParentRepo.instance
        .addUserAsCoParent(state.invitationId);
    changeProps(actionStatus: result);
  }

  Future<void> reject() async {
    changeProps(actionStatus: const ApiResultStatus.loading());
    final ApiResultStatus result = await CoParentRepo.instance.rejectInvitation(
      invitationId: state.invitationId,
    );
    changeProps(actionStatus: result);
  }
}
