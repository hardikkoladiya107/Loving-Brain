import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/ask_expert_models.dart';

/// Multilingual safety & privacy filter + curated catalog content for Phase C
/// Programs, Rest Together, Short Programs, and Ask an Expert screens.
class AskExpertSafetyFilter {
  AskExpertSafetyFilter._();

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}',
  );
  static final RegExp _explicitUrlPattern = RegExp(
    r'(?:https?:\/\/|www\.)\S+',
    caseSensitive: false,
  );
  static final RegExp _bareDomainPattern = RegExp(
    r'\b[a-z0-9\-]{2,}\.(?:com|in|org|net|co\.in)\b',
  );
  static final RegExp _calendarDatePattern = RegExp(
    r'\b(?:\d{4}[-/]\d{1,2}[-/]\d{1,2}|\d{1,2}[-/]\d{1,2}[-/]\d{2,4})\b',
  );
  static final RegExp _phonePattern = RegExp(
    r'(?<!\d)(?:\+?\d[\s\-().]?){8,}(?!\d)',
  );

  /// Additional Ask an Expert specific safety phrases combined with the shared
  /// multilingual emergency detector. Keyword matching is a safety aid only.
  static const List<String> _extraAskExpertSafetyTerms = <String>[
    'blood in stool',
    'poison',
    'poisoning',
    'fits',
    'hurt my child',
    'harm my baby',
    'खून',
    'നീല',
    'நீலம்',
  ];

  static bool _matchesSafetyTerm(String text, String term) {
    final bool hasNonAscii = term.runes.any((int r) => r > 127);
    if (hasNonAscii) {
      return text.toLowerCase().contains(term.toLowerCase());
    }
    return RegExp(
      '\\b${RegExp.escape(term)}\\b',
      caseSensitive: false,
    ).hasMatch(text);
  }

  static AskExpertSafetyResult evaluate(String input) {
    final String trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const AskExpertSafetyResult();
    }

    final String activeText = EmergencyDetector.stripNegatedClauses(trimmed);
    bool redFlag = EmergencyDetector.isEmergency(trimmed);
    String reason = redFlag ? 'acute_emergency' : '';

    if (!redFlag) {
      for (final String term in _extraAskExpertSafetyTerms) {
        if (_matchesSafetyTerm(activeText, term)) {
          redFlag = true;
          reason = term;
          break;
        }
      }
    }

    final String textWithoutDates = trimmed.replaceAll(
      _calendarDatePattern,
      ' ',
    );
    final bool hasContact =
        _emailPattern.hasMatch(trimmed) ||
        _explicitUrlPattern.hasMatch(trimmed) ||
        _bareDomainPattern.hasMatch(trimmed) ||
        _phonePattern.hasMatch(textWithoutDates);

    return AskExpertSafetyResult(
      isUrgentRedFlag: redFlag,
      hasContactDetails: hasContact,
      matchedReason: reason,
    );
  }
}

class ProgramsAndExpertContent {
  ProgramsAndExpertContent._();

  static const MembershipConfig defaultConfig = MembershipConfig();

  static List<({int week, String title, String focus, List<String> tasks})>
  get restTogetherWeeks =>
      <({int week, String title, String focus, List<String> tasks})>[
        (
          week: 1,
          title: AppLocale.trStatic(
            LocaleKeys.rtWeek1Title,
            'Understand sleep',
          ),
          focus: AppLocale.trStatic(
            LocaleKeys.rtWeek1Focus,
            'Build calm bedtime timing and read subtle sleep cues.',
          ),
          tasks: <String>[
            AppLocale.trStatic(
              LocaleKeys.rtWeek1Task1,
              'Understanding overtiredness (Video · 6 min)',
            ),
            AppLocale.trStatic(
              LocaleKeys.rtWeek1Task2,
              'Recognising early sleep cues (Reading · 3 min)',
            ),
            AppLocale.trStatic(
              LocaleKeys.rtWeek1Task3,
              'Note wake windows for 3 evenings',
            ),
          ],
        ),
        (
          week: 2,
          title: AppLocale.trStatic(
            LocaleKeys.rtWeek2Title,
            'Build better routines',
          ),
          focus: AppLocale.trStatic(
            LocaleKeys.rtWeek2Focus,
            'Shape a predictable, low-stress 20-minute wind-down.',
          ),
          tasks: <String>[
            AppLocale.trStatic(
              LocaleKeys.rtWeek2Task1,
              'Build a calmer wind-down (Today · 5 min)',
            ),
            AppLocale.trStatic(
              LocaleKeys.rtWeek2Task2,
              'Align dim lights and quiet voice cues',
            ),
            AppLocale.trStatic(
              LocaleKeys.rtWeek2Task3,
              'Review mid-program check-in notes',
            ),
          ],
        ),
        (
          week: 3,
          title: AppLocale.trStatic(
            LocaleKeys.rtWeek3Title,
            'Strengthen habits',
          ),
          focus: AppLocale.trStatic(
            LocaleKeys.rtWeek3Focus,
            'Handle short naps, travel days, and steady maintenance.',
          ),
          tasks: <String>[
            AppLocale.trStatic(
              LocaleKeys.rtWeek3Task1,
              'Supporting night stirrings gently (Video · 5 min)',
            ),
            AppLocale.trStatic(
              LocaleKeys.rtWeek3Task2,
              'Plan for busy or disrupted evenings',
            ),
            AppLocale.trStatic(
              LocaleKeys.rtWeek3Task3,
              'Celebrate small routine wins',
            ),
          ],
        ),
      ];

  static List<({String question, String answer})>
  get restTogetherFaqs => <({String question, String answer})>[
    (
      question: AppLocale.trStatic(
        LocaleKeys.rtFaqMentorQ,
        'How does mentor support work?',
      ),
      answer: AppLocale.trStatic(
        LocaleKeys.rtFaqMentorA,
        'You follow guided daily steps with scheduled live group sessions and asynchronous mentor Q&A inside the program space. This is educational coaching, not 1:1 clinical consultation.',
      ),
    ),
    (
      question: AppLocale.trStatic(
        LocaleKeys.rtFaqSubQ,
        'Do I need a subscription?',
      ),
      answer: AppLocale.trStatic(
        LocaleKeys.rtFaqSubA,
        'No. Rest Together is a one-time purchase and does not require a monthly LovingBrain Plus subscription or a Clinic Care Pass.',
      ),
    ),
  ];

  static ShortProgramItem _makeShortProgram({
    required String programId,
    required String title,
    required String categoryLabel,
    required String description,
    required int accentColorHex,
    required int cardTintHex,
    required List<ShortProgramLessonItem> lessons,
  }) {
    return ShortProgramItem(
      programId: programId,
      title: title,
      categoryLabel: categoryLabel,
      description: description,
      lessonCountLabel: AppLocale.trStatic(
        LocaleKeys.spGuidesCount,
        '${lessons.length} guides · Quick guides · Self-paced',
        namedArgs: <String, String>{'count': lessons.length.toString()},
      ),
      accentColorHex: accentColorHex,
      cardTintHex: cardTintHex,
      lessons: lessons,
    );
  }

  static List<ShortProgramItem> get shortPrograms => <ShortProgramItem>[
    _makeShortProgram(
      programId: 'thyroid_health',
      title: AppLocale.trStatic(LocaleKeys.spThyroidTitle, 'Thyroid Health'),
      categoryLabel: AppLocale.trStatic(
        LocaleKeys.catParentWellbeing,
        'Parent wellbeing',
      ),
      description: AppLocale.trStatic(
        LocaleKeys.spThyroidDesc,
        'Understand thyroid health and make informed choices about your wellbeing.',
      ),
      accentColorHex: 0xFF9E6200,
      cardTintHex: 0xFFFFF2BC,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'th_1',
          title: AppLocale.trStatic(
            LocaleKeys.spThyroidL1Title,
            'What is the thyroid?',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinGuide,
            '5-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spThyroidL1Sum,
            'A clear, everyday overview of how thyroid hormones affect postpartum energy and mood.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spThyroidL1K1,
              'Postpartum fatigue can overlap with thyroid shifts.',
            ),
            AppLocale.trStatic(
              LocaleKeys.spThyroidL1K2,
              'Share lingering symptoms clearly with your doctor.',
            ),
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'th_2',
          title: AppLocale.trStatic(
            LocaleKeys.spThyroidL2Title,
            'Understanding thyroid symptoms',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinLesson,
            '6-minute lesson',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spThyroidL2Sum,
            'Notice persistent tiredness, temperature sensitivity, and mood changes without self-diagnosing.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spThyroidL2K1,
              'Track energy and sleep alongside physical symptoms.',
            ),
            AppLocale.trStatic(
              LocaleKeys.spThyroidL2K2,
              'Prepare specific questions before a blood test visit.',
            ),
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'th_3',
          title: AppLocale.trStatic(
            LocaleKeys.spThyroidL3Title,
            'Everyday nutrition basics',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinGuide,
            '5-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spThyroidL3Sum,
            'Balanced meal habits that support steady daytime energy alongside medical care.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spThyroidL3K1,
              'Keep regular balanced meals rather than restrictive diets.',
            ),
          ],
        ),
        ShortProgramLessonItem(
          lessonId: 'th_4',
          title: AppLocale.trStatic(
            LocaleKeys.spThyroidL4Title,
            'Preparing for your doctor visit',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur4MinGuide,
            '4-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spThyroidL4Sum,
            'A simple checklist for discussing lab tests and follow-ups with your physician.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spThyroidL4K1,
              'Bring timeline notes of symptoms and medications.',
            ),
          ],
        ),
      ],
    ),
    _makeShortProgram(
      programId: 'better_sleep_parents',
      title: AppLocale.trStatic(
        LocaleKeys.spParentSleepTitle,
        'Better Sleep for Parents',
      ),
      categoryLabel: AppLocale.trStatic(
        LocaleKeys.catSleepRest,
        'Sleep & rest',
      ),
      description: AppLocale.trStatic(
        LocaleKeys.spParentSleepDesc,
        'Practical rest recovery strategies for exhausted parents during broken nights.',
      ),
      accentColorHex: 0xFF5D53D0,
      cardTintHex: 0xFFEFEBFD,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'bsp_1',
          title: AppLocale.trStatic(
            LocaleKeys.spParentSleepL1Title,
            'Restorative micro-rest cycles',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinGuide,
            '5-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spParentSleepL1Sum,
            'How 20-minute quiet rest breaks help reset nervous-system exhaustion between feeds.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spParentSleepL1K1,
              'Keep lights low during night shifts so you fall back asleep faster.',
            ),
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'bsp_2',
          title: AppLocale.trStatic(
            LocaleKeys.spParentSleepL2Title,
            'Splitting night care fairly',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinGuide,
            '6-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spParentSleepL2Sum,
            'Structuring 4-hour uninterrupted sleep stretches when co-parenting.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spParentSleepL2K1,
              'Protect one uninterrupted block per caregiver when possible.',
            ),
          ],
        ),
      ],
    ),
    _makeShortProgram(
      programId: 'manage_everyday_stress',
      title: AppLocale.trStatic(
        LocaleKeys.spStressTitle,
        'Manage Everyday Stress',
      ),
      categoryLabel: AppLocale.trStatic(
        LocaleKeys.catEmotionalWellbeing,
        'Emotional wellbeing',
      ),
      description: AppLocale.trStatic(
        LocaleKeys.spStressDesc,
        'Grounding techniques when crying, sensory overload, and daily demands stack up.',
      ),
      accentColorHex: 0xFFC75B39,
      cardTintHex: 0xFFFFEFE9,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'mes_1',
          title: AppLocale.trStatic(
            LocaleKeys.spStressL1Title,
            'Notice your stress signals early',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur4MinGuide,
            '4-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spStressL1Sum,
            'Spot jaw tension and fast breathing before reacting during tough moments.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spStressL1K1,
              'A slow exhale signals safety to your own nervous system first.',
            ),
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'mes_2',
          title: AppLocale.trStatic(
            LocaleKeys.spStressL2Title,
            'Two-minute sensory reset',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinGuide,
            '5-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spStressL2Sum,
            'Practical grounding steps after a crying spell or bedtime struggle.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spStressL2K1,
              'Lower room volume and step out for 30 seconds if child is safe.',
            ),
          ],
        ),
      ],
    ),
    _makeShortProgram(
      programId: 'feeding_nutrition',
      title: AppLocale.trStatic(
        LocaleKeys.spFeedingNutTitle,
        'Feeding & Nutrition',
      ),
      categoryLabel: AppLocale.trStatic(
        LocaleKeys.catEverydayParenting,
        'Everyday parenting',
      ),
      description: AppLocale.trStatic(
        LocaleKeys.spFeedingNutDesc,
        'Low-pressure mealtime habits, responsive cues, and transitioning to family textures.',
      ),
      accentColorHex: 0xFF2B7A56,
      cardTintHex: 0xFFEAF7EF,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'fn_1',
          title: AppLocale.trStatic(
            LocaleKeys.spFeedingL1Title,
            'Responsive mealtime pressure-free setup',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinGuide,
            '5-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spFeedingL1Sum,
            'Supporting curiosity around new textures without battles at the table.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spFeedingL1K1,
              'Familiar foods paired with one tiny new food encourage relaxed exploration.',
            ),
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'fn_2',
          title: AppLocale.trStatic(
            LocaleKeys.spFeedingL2Title,
            'Building simple family plates',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinGuide,
            '6-minute guide',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.spFeedingL2Sum,
            'Adapting everyday home meals safely for infants and toddlers.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.spFeedingL2K1,
              'Focus on soft mashable textures and relaxed pacing.',
            ),
          ],
        ),
      ],
    ),
  ];

  static ShortProgramItem? shortProgramById(String id) {
    for (final ShortProgramItem item in shortPrograms) {
      if (item.programId == id) {
        return item;
      }
    }
    return null;
  }

  static List<ExpertAnswerItem>
  get reviewedLibraryAnswers => <ExpertAnswerItem>[
    ExpertAnswerItem(
      answerId: 'ans_bedtime_resist',
      topic: ExpertTopic.sleep,
      topicLabel: AppLocale.trStatic(
        LocaleKeys.qaTopicSleepRoutines,
        'Sleep & routines',
      ),
      question: AppLocale.trStatic(
        LocaleKeys.qa1Q,
        'Why does my toddler resist bedtime?',
      ),
      previewExcerpt: AppLocale.trStatic(
        LocaleKeys.qa1Short,
        'A change in routine or a difficult transition can make bedtime feel harder. Every child is different; look at the context rather than a single difficult night.',
      ),
      reviewerLabel: AppLocale.trStatic(
        LocaleKeys.qaReviewerExpertTeam,
        'Expert team',
      ),
      reviewerStatusNote: AppLocale.trStatic(
        LocaleKeys.qaIllustrativePendingNote,
        'Illustrative library entry · review details pending',
      ),
      understanding: AppLocale.trStatic(
        LocaleKeys.qa1Short,
        'A change in routine or a difficult transition can make bedtime feel harder. Every child is different; look at the context rather than a single difficult night.',
      ),
      whatYouCanTry: <String>[
        AppLocale.trStatic(
          LocaleKeys.qa1Step1,
          'Keep the order of your evening routine familiar.',
        ),
        AppLocale.trStatic(
          LocaleKeys.qa1Step2,
          'Notice what happens before bedtime and record any useful observations.',
        ),
      ],
      whenToSeekCare: AppLocale.trStatic(
        LocaleKeys.qa1Esc,
        'Discuss ongoing concerns or major changes in sleep with your pediatrician.',
      ),
      meTooCount: 24,
    ),
    ExpertAnswerItem(
      answerId: 'ans_try_new_foods',
      topic: ExpertTopic.feeding,
      topicLabel: AppLocale.trStatic(
        LocaleKeys.qaTopicFeedingNutrition,
        'Feeding & nutrition',
      ),
      question: AppLocale.trStatic(
        LocaleKeys.qa2Q,
        'How can I encourage my child to try new foods?',
      ),
      previewExcerpt: AppLocale.trStatic(
        LocaleKeys.qa2Short,
        'Mealtimes can be an opportunity to explore food without turning eating into a performance. Children may need time to become familiar with a new food.',
      ),
      reviewerLabel: AppLocale.trStatic(
        LocaleKeys.qaReviewerMentorAnswer,
        'Mentor answer',
      ),
      reviewerStatusNote: AppLocale.trStatic(
        LocaleKeys.qaIllustrativePendingNote,
        'Illustrative library entry · review details pending',
      ),
      understanding: AppLocale.trStatic(
        LocaleKeys.qa2Detail,
        'Repeated gentle exposure without pressure lets children warm up to unfamiliar smells and textures at their own pace.',
      ),
      whatYouCanTry: <String>[
        AppLocale.trStatic(
          LocaleKeys.qa2Step1,
          'Serve one familiar food alongside a small taste of something new.',
        ),
        AppLocale.trStatic(
          LocaleKeys.qa2Step2,
          'Let your child touch or smell the food without coaxing bites.',
        ),
      ],
      whenToSeekCare: AppLocale.trStatic(
        LocaleKeys.qa2Esc,
        'Consult your pediatrician if gagging persists on soft foods or weight gain slows.',
      ),
      meTooCount: 18,
    ),
    ExpertAnswerItem(
      answerId: 'ans_evening_tantrums',
      topic: ExpertTopic.behaviour,
      topicLabel: AppLocale.trStatic(
        LocaleKeys.qaTopicBehaviourFeelings,
        'Behaviour & feelings',
      ),
      question: AppLocale.trStatic(
        LocaleKeys.qa3Q,
        'Why are tantrums stronger right before dinner?',
      ),
      previewExcerpt: AppLocale.trStatic(
        LocaleKeys.qa3Short,
        'Late afternoon combines hunger, sensory tiredness, and transition fatigue, reducing your child’s frustration buffer.',
      ),
      reviewerLabel: AppLocale.trStatic(
        LocaleKeys.qaReviewerExpertTeam,
        'Expert team',
      ),
      reviewerStatusNote: AppLocale.trStatic(
        LocaleKeys.qaIllustrativePendingNote,
        'Illustrative library entry · review details pending',
      ),
      understanding: AppLocale.trStatic(
        LocaleKeys.qa3Detail,
        'Late afternoon combines hunger, sensory tiredness, and transition fatigue. Behaviour struggles often mirror body tiredness.',
      ),
      whatYouCanTry: <String>[
        AppLocale.trStatic(
          LocaleKeys.qa3Step1,
          'Offer an early small snack and calm quiet play before evening chores.',
        ),
        AppLocale.trStatic(
          LocaleKeys.qa3Step2,
          'Keep instructions short and stay nearby while emotions pass.',
        ),
      ],
      whenToSeekCare: AppLocale.trStatic(
        LocaleKeys.qa3Esc,
        'Speak with your pediatrician if frequent distress interferes with sleep, eating, or safety.',
      ),
      meTooCount: 19,
    ),
    ExpertAnswerItem(
      answerId: 'ans_parent_overwhelm',
      topic: ExpertTopic.wellbeing,
      topicLabel: AppLocale.trStatic(
        LocaleKeys.catParentWellbeing,
        'Parent wellbeing',
      ),
      question: AppLocale.trStatic(
        LocaleKeys.qa4Q,
        'How do I stay calm when nothing seems to soothe crying?',
      ),
      previewExcerpt: AppLocale.trStatic(
        LocaleKeys.qa4Short,
        'Short moments of overwhelm are a normal human signal that your own nervous system needs a pause too.',
      ),
      reviewerLabel: AppLocale.trStatic(
        LocaleKeys.qaReviewerMentorAnswer,
        'Mentor answer',
      ),
      reviewerStatusNote: AppLocale.trStatic(
        LocaleKeys.qaIllustrativePendingNote,
        'Illustrative library entry · review details pending',
      ),
      understanding: AppLocale.trStatic(
        LocaleKeys.qa4Detail,
        'Persistent crying activates stress reflexes in every caregiver. Pausing briefly protects both you and your child.',
      ),
      whatYouCanTry: <String>[
        AppLocale.trStatic(
          LocaleKeys.qa4Step1,
          'Place your child safely on their back in the crib for 2 minutes if needed.',
        ),
        AppLocale.trStatic(
          LocaleKeys.qa4Step2,
          'Step back, breathe out slowly, and swap turns with another caregiver when available.',
        ),
      ],
      whenToSeekCare: AppLocale.trStatic(
        LocaleKeys.qa4Esc,
        'If you feel persistently sad, panicked, or unsafe, reach out promptly to your doctor or local support line.',
      ),
      meTooCount: 31,
    ),
  ];
}
