import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/co_parent_invitation_helpers.dart';
import 'package:loving_brain/other/pending_invitation_manager.dart';
import 'package:loving_brain/other/snack_bar.dart';
import 'package:loving_brain/repo/co_parent_repo.dart';
import 'package:loving_brain/router/route_paths.dart';

/// After login/register/OTP, open the respond screen when an invite is pending.
Future<bool> navigateForPendingInvitation({
  required BuildContext context,
  required UserModel userModel,
  required GoRouter router,
}) async {
  String invitationId = '';
  if (PendingInvitationManager.hasPending()) {
    invitationId = PendingInvitationManager.getId();
    final String pendingRecipient = PendingInvitationManager.getEmail();
    if (pendingRecipient.isNotEmpty &&
        !CoParentInvitationHelpers.recipientsMatch(
          invitedRecipient: pendingRecipient,
          loggedEmail: userModel.email ?? '',
          loggedPhone: userModel.phoneNumber ?? '',
        )) {
      await PendingInvitationManager.clear();
      showSnackBar(
        message: AppLocale.trStatic(
          LocaleKeys.coParentInvitationEmailMismatch,
          'This invitation was sent to a different email address.',
        ),
        type: SnackBarType.ERROR,
      );
      return false;
    }
  } else {
    final String loggedEmail = (userModel.email ?? '').trim().toLowerCase();
    final String loggedPhone = (userModel.phoneNumber ?? '').trim();
    final String lookupIdentifier = loggedEmail.isNotEmpty
        ? loggedEmail
        : loggedPhone;
    if (lookupIdentifier.isNotEmpty) {
      invitationId =
          await CoParentRepo.instance.checkPendingInvitationForUser(
            lookupIdentifier,
          ) ??
          '';
    }
  }

  if (invitationId.trim().isEmpty) {
    return false;
  }

  if (!context.mounted) return false;
  router.go(
    RoutePaths.inviteRespond,
    extra: <String, dynamic>{'invitationId': invitationId.trim()},
  );
  return true;
}
