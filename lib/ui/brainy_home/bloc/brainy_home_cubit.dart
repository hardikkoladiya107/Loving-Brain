import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loving_brain/core/ai_data_tools.dart';
import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/pilot_feature_flags.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/child_model.dart';
import 'package:loving_brain/model/user_model.dart';
import 'package:loving_brain/other/preferances.dart';
import 'package:loving_brain/repo/auth_repo.dart';

import 'brainy_home_state.dart';

/// Cubit managing Screen 37 (Brainy Home).
/// Conforms to AGENTS.md §3.1 and §4.2.
class BrainyHomeCubit extends Cubit<BrainyHomeState> {
  BrainyHomeCubit() : super(const BrainyHomeState());

  static List<String> get defaultQuestions => <String>[
    AppLocale.trStatic(
      LocaleKeys.defaultQuestionBedtimeHarder,
      'Why is bedtime harder lately?',
    ),
    AppLocale.trStatic(
      LocaleKeys.qWhatCanITryTonight,
      'What can I try tonight?',
    ),
    AppLocale.trStatic(
      LocaleKeys.qEveningMeltdowns,
      'How to handle evening meltdowns?',
    ),
  ];

  static Map<String, List<String>> get _topicQuestions =>
      <String, List<String>>{
        'Behaviour': <String>[
          AppLocale.trStatic(
            LocaleKeys.qWhatHelpsOverwhelmed,
            'What helps when they\'re overwhelmed?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qSuddenMeltdowns,
            'Why do sudden meltdowns happen?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qPublicTantrums,
            'How do I handle public tantrums?',
          ),
        ],
        'Sleep': <String>[
          AppLocale.trStatic(
            LocaleKeys.qTypicalBedtimeAge,
            'What\'s a typical bedtime for this age?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qWindingDownSmoother,
            'How can I make winding down smoother?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qNightWakings,
            'What should I do during night wakings?',
          ),
        ],
        'Routines': <String>[
          AppLocale.trStatic(
            LocaleKeys.qSimpleEveningRoutine,
            'How do I start a simple evening routine?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qMorningTransitions,
            'Tips for smoother morning transitions?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qRoutineDisruptions,
            'How to handle routine disruptions?',
          ),
        ],
        'Milestones': <String>[
          AppLocale.trStatic(
            LocaleKeys.qIsNormalForChildAge,
            'Is this normal for my child\'s age?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qWhatCanITryTonight,
            'What can I try tonight?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qCalmerEveningRoutine,
            'How can I build a calmer evening routine?',
          ),
        ],
        'Mood': <String>[
          AppLocale.trStatic(
            LocaleKeys.qMoodWhyCranky,
            'Why is my child unusually fussy today?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qMoodHelpCalmDown,
            'How can I soothe big feelings calmly?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qMoodConnectionSteps,
            'Simple ways to reconnect after a tough day?',
          ),
        ],
        'Health': <String>[
          AppLocale.trStatic(
            LocaleKeys.qHealthComfortCare,
            'How to keep a mild, unwell child comfortable?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qHealthWhenCallDoctor,
            'When should I check with our pediatrician?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qHealthHydrationRest,
            'Gentle tips for rest and fluids today?',
          ),
        ],
        'General': <String>[
          AppLocale.trStatic(
            LocaleKeys.qGeneralDailyRhythm,
            'How do I build a calmer daily rhythm?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qGeneralPartnerTeam,
            'How can my partner and I stay aligned on routines?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qIsNormalForChildAge,
            'Is this normal for my child\'s age?',
          ),
        ],
      };

  void changeProps({
    String? selectedTopic,
    String? chatText,
    String? parentName,
    String? childName,
    List<String>? suggestedQuestions,
  }) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        selectedTopic: selectedTopic ?? state.selectedTopic,
        chatText: chatText ?? state.chatText,
        parentName: parentName ?? state.parentName,
        childName: childName ?? state.childName,
        suggestedQuestions: suggestedQuestions ?? state.suggestedQuestions,
      ),
    );
  }

  void reset() {
    if (isClosed) {
      return;
    }
    emit(const BrainyHomeState());
  }

  Future<void> init() async {
    final UserModel? user = preferences.getUserModel();
    final ChildModel? child = preferences.getChildModel();

    final String pName =
        (user?.parentName != null && user!.parentName!.trim().isNotEmpty)
        ? user.parentName!.trim()
        : AppLocale.trStatic(LocaleKeys.roleParent, 'Parent');
    final String cName =
        (child?.childName != null && child!.childName!.trim().isNotEmpty)
        ? child.childName!.trim()
        : (user?.childName != null && user!.childName!.trim().isNotEmpty)
        ? user.childName!.trim()
        : AppLocale.trStatic(LocaleKeys.yourChild, 'your child');

    final String activeTopic = state.selectedTopic.trim();
    final List<String> contextQuestions = activeTopic.isNotEmpty
        ? List<String>.from(_topicQuestions[activeTopic] ?? defaultQuestions)
        : await _questionsFromRecentContext(child);

    changeProps(
      parentName: pName,
      childName: cName,
      selectedTopic: activeTopic,
      suggestedQuestions: contextQuestions,
    );

    if (user?.uid != null && user!.uid!.isNotEmpty) {
      try {
        final UserModel? freshUser = await AuthRepo.instance
            .syncUserAndDefaultChild(uId: user.uid!);
        if (freshUser != null) {
          final ChildModel? freshChild = preferences.getChildModel();
          final String updatedPName =
              (freshUser.parentName != null &&
                  freshUser.parentName!.trim().isNotEmpty)
              ? freshUser.parentName!.trim()
              : pName;
          final String updatedCName =
              (freshChild?.childName != null &&
                  freshChild!.childName!.trim().isNotEmpty)
              ? freshChild.childName!.trim()
              : (freshUser.childName != null &&
                    freshUser.childName!.trim().isNotEmpty)
              ? freshUser.childName!.trim()
              : cName;
          changeProps(parentName: updatedPName, childName: updatedCName);
        }
      } catch (_) {}
    }
  }

  Future<List<String>> _questionsFromRecentContext(ChildModel? child) async {
    try {
      final BrainyContextSummary summary =
          await AiDataTools.buildFourteenDayContext(childModel: child);
      if (summary.hasSleepSignals && !summary.hasBehaviourSignals) {
        return List<String>.from(_topicQuestions['Sleep']!);
      }
      if (summary.hasBehaviourSignals && !summary.hasSleepSignals) {
        return List<String>.from(_topicQuestions['Behaviour']!);
      }
      if (summary.hasSleepSignals && summary.hasBehaviourSignals) {
        return <String>[
          AppLocale.trStatic(
            LocaleKeys.defaultQuestionBedtimeHarder,
            'Why is bedtime harder lately?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qWhatHelpsOverwhelmed,
            'What helps when they\'re overwhelmed?',
          ),
          AppLocale.trStatic(
            LocaleKeys.qWhatCanITryTonight,
            'What can I try tonight?',
          ),
        ];
      }
    } catch (_) {}
    return List<String>.from(defaultQuestions);
  }

  void setTopic(String topic) {
    if (topic == 'Milestones' && !PilotFeatureFlags.instance.enableMilestones) {
      return;
    }
    if (state.selectedTopic == topic) {
      changeProps(
        selectedTopic: '',
        suggestedQuestions: List<String>.from(defaultQuestions),
      );
    } else {
      changeProps(
        selectedTopic: topic,
        suggestedQuestions:
            _topicQuestions[topic] ?? List<String>.from(defaultQuestions),
      );
    }
  }

  void updateChatText(String value) {
    changeProps(chatText: value);
  }

  void clearChatText() {
    changeProps(chatText: '');
  }
}
