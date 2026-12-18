import 'package:loving_brain/core/emergency_detector.dart';
import 'package:loving_brain/model/ask_expert_models.dart';

/// Multilingual safety & privacy filter + curated catalog content for Phase C
/// Programs, Rest Together, Short Programs, and Ask an Expert screens.
class AskExpertSafetyFilter {
  AskExpertSafetyFilter._();

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}',
  );
  static final RegExp _urlPattern = RegExp(
    r'(https?:\/\/|www\.|[a-zA-Z0-9\-]+\.(com|in|org|net)\b)',
    caseSensitive: false,
  );
  static final RegExp _phonePattern = RegExp(r'(?:\+?\d[\s\-().]?){8,}');

  /// Multilingual red-flag terms covering English, Malayalam, Hindi, and Tamil.
  /// Keyword matching is a safety aid, not a guarantee of triage.
  static const List<String> _redFlagTerms = <String>[
    // English
    'difficulty breathing',
    'trouble breathing',
    'not breathing',
    'stopped breathing',
    'turning blue',
    'blue lips',
    'seizure',
    'convulsion',
    'fits',
    'unresponsive',
    "won't wake",
    'cannot wake',
    'blood in stool',
    'vomiting blood',
    'coughing blood',
    'poison',
    'swallowed battery',
    'hurt my child',
    'harm my baby',
    // Hindi (Devanagari & transliterated)
    'सांस लेने में',
    'साँस लेने',
    'सांस नहीं',
    'नीला पड़',
    'नीले होंठ',
    'दौरा',
    'दौरे',
    'बेहोश',
    'होश नहीं',
    'खून',
    'उल्टी में खून',
    'saans lene',
    'behosh',
    'daura',
    // Malayalam
    'ശ്വാസം',
    'ശ്വാസതടസ്സം',
    'ശ്വാസംമുട്ടൽ',
    'നീല',
    'അപസ്മാരം',
    'ബോധരഹിതം',
    'ബോധമില്ല',
    'രക്തം',
    // Tamil
    'மூச்சு',
    'சுவாசம்',
    'நீலம்',
    'வலிப்பு',
    'மயக்கம்',
    'சுயநினைவு',
    'இரத்தம்',
  ];

  static AskExpertSafetyResult evaluate(String input) {
    final String trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const AskExpertSafetyResult();
    }

    final String lower = trimmed.toLowerCase();
    bool redFlag = EmergencyDetector.isEmergency(trimmed);
    String reason = redFlag ? 'acute_emergency' : '';

    if (!redFlag) {
      for (final String term in _redFlagTerms) {
        if (lower.contains(term.toLowerCase())) {
          redFlag = true;
          reason = term;
          break;
        }
      }
    }

    final bool hasContact =
        _emailPattern.hasMatch(trimmed) ||
        _urlPattern.hasMatch(trimmed) ||
        _phonePattern.hasMatch(trimmed);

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

  static const List<({int week, String title, String focus, List<String> tasks})>
  restTogetherWeeks =
      <({int week, String title, String focus, List<String> tasks})>[
        (
          week: 1,
          title: 'Understand sleep',
          focus: 'Build calm bedtime timing and read subtle sleep cues.',
          tasks: <String>[
            'Understanding overtiredness (Video · 6 min)',
            'Recognising early sleep cues (Reading · 3 min)',
            'Note wake windows for 3 evenings',
          ],
        ),
        (
          week: 2,
          title: 'Build better routines',
          focus: 'Shape a predictable, low-stress 20-minute wind-down.',
          tasks: <String>[
            'Build a calmer wind-down (Today · 5 min)',
            'Align dim lights and quiet voice cues',
            'Review mid-program check-in notes',
          ],
        ),
        (
          week: 3,
          title: 'Strengthen habits',
          focus: 'Handle short naps, travel days, and steady maintenance.',
          tasks: <String>[
            'Supporting night stirrings gently (Video · 5 min)',
            'Plan for busy or disrupted evenings',
            'Celebrate small routine wins',
          ],
        ),
      ];

  static const List<({String question, String answer})> restTogetherFaqs =
      <({String question, String answer})>[
        (
          question: 'How does mentor support work?',
          answer:
              'You follow guided daily steps with scheduled live group sessions and asynchronous mentor Q&A inside the program space. This is educational coaching, not 1:1 clinical consultation.',
        ),
        (
          question: 'Do I need a subscription?',
          answer:
              'No. Rest Together is a one-time purchase and does not require a monthly LovingBrain Plus subscription or a Clinic Care Pass.',
        ),
      ];

  static const List<ShortProgramItem> shortPrograms = <ShortProgramItem>[
    ShortProgramItem(
      programId: 'thyroid_health',
      title: 'Thyroid Health',
      categoryLabel: 'Parent wellbeing',
      description:
          'Understand thyroid health and make informed choices about your wellbeing.',
      lessonCountLabel: '12 lessons · Quick guides · Self-paced',
      accentColorHex: 0xFF9E6200,
      cardTintHex: 0xFFFFF2BC,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'th_1',
          title: 'What is the thyroid?',
          durationLabel: '5-minute guide',
          summary:
              'A clear, everyday overview of how thyroid hormones affect postpartum energy and mood.',
          keyTakeaways: <String>[
            'Postpartum fatigue can overlap with thyroid shifts.',
            'Share lingering symptoms clearly with your doctor.',
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'th_2',
          title: 'Understanding thyroid symptoms',
          durationLabel: '6-minute lesson',
          summary:
              'Notice persistent tiredness, temperature sensitivity, and mood changes without self-diagnosing.',
          keyTakeaways: <String>[
            'Track energy and sleep alongside physical symptoms.',
            'Prepare specific questions before a blood test visit.',
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'th_3',
          title: 'Everyday nutrition basics',
          durationLabel: '5-minute guide',
          summary:
              'Balanced meal habits that support steady daytime energy alongside medical care.',
          keyTakeaways: <String>[
            'Keep regular balanced meals rather than restrictive diets.',
          ],
        ),
        ShortProgramLessonItem(
          lessonId: 'th_4',
          title: 'Preparing for your doctor visit',
          durationLabel: '4-minute guide',
          summary:
              'A simple checklist for discussing lab tests and follow-ups with your physician.',
          keyTakeaways: <String>[
            'Bring timeline notes of symptoms and medications.',
          ],
        ),
      ],
    ),
    ShortProgramItem(
      programId: 'better_sleep_parents',
      title: 'Better Sleep for Parents',
      categoryLabel: 'Sleep & rest',
      description:
          'Practical rest recovery strategies for exhausted parents during broken nights.',
      lessonCountLabel: '6 lessons · Quick guides · Self-paced',
      accentColorHex: 0xFF5D53D0,
      cardTintHex: 0xFFEFEBFD,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'bsp_1',
          title: 'Restorative micro-rest cycles',
          durationLabel: '5-minute guide',
          summary:
              'How 20-minute quiet rest breaks help reset nervous-system exhaustion between feeds.',
          keyTakeaways: <String>[
            'Keep lights low during night shifts so you fall back asleep faster.',
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'bsp_2',
          title: 'Splitting night care fairly',
          durationLabel: '6-minute guide',
          summary:
              'Structuring 4-hour uninterrupted sleep stretches when co-parenting.',
          keyTakeaways: <String>[
            'Protect one uninterrupted block per caregiver when possible.',
          ],
        ),
      ],
    ),
    ShortProgramItem(
      programId: 'manage_everyday_stress',
      title: 'Manage Everyday Stress',
      categoryLabel: 'Emotional wellbeing',
      description:
          'Grounding techniques when crying, sensory overload, and daily demands stack up.',
      lessonCountLabel: '8 lessons · Quick guides · Self-paced',
      accentColorHex: 0xFFC75B39,
      cardTintHex: 0xFFFFEFE9,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'mes_1',
          title: 'Notice your stress signals early',
          durationLabel: '4-minute guide',
          summary:
              'Spot jaw tension and fast breathing before reacting during tough moments.',
          keyTakeaways: <String>[
            'A slow exhale signals safety to your own nervous system first.',
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'mes_2',
          title: 'Two-minute sensory reset',
          durationLabel: '5-minute guide',
          summary:
              'Practical grounding steps after a crying spell or bedtime struggle.',
          keyTakeaways: <String>[
            'Lower room volume and step out for 30 seconds if child is safe.',
          ],
        ),
      ],
    ),
    ShortProgramItem(
      programId: 'feeding_nutrition',
      title: 'Feeding & Nutrition',
      categoryLabel: 'Everyday parenting',
      description:
          'Low-pressure mealtime habits, responsive cues, and transitioning to family textures.',
      lessonCountLabel: '8 lessons · Quick guides · Self-paced',
      accentColorHex: 0xFF2B7A56,
      cardTintHex: 0xFFEAF7EF,
      lessons: <ShortProgramLessonItem>[
        ShortProgramLessonItem(
          lessonId: 'fn_1',
          title: 'Responsive mealtime pressure-free setup',
          durationLabel: '5-minute guide',
          summary:
              'Supporting curiosity around new textures without battles at the table.',
          keyTakeaways: <String>[
            'Familiar foods paired with one tiny new food encourage relaxed exploration.',
          ],
          isPreview: true,
        ),
        ShortProgramLessonItem(
          lessonId: 'fn_2',
          title: 'Building simple family plates',
          durationLabel: '6-minute guide',
          summary:
              'Adapting everyday home meals safely for infants and toddlers.',
          keyTakeaways: <String>[
            'Focus on soft mashable textures and relaxed pacing.',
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

  static const List<ExpertAnswerItem> reviewedLibraryAnswers =
      <ExpertAnswerItem>[
        ExpertAnswerItem(
          answerId: 'ans_bedtime_resist',
          topic: ExpertTopic.sleep,
          topicLabel: 'Sleep & routines',
          question: 'Why does my toddler resist bedtime?',
          previewExcerpt:
              'A change in routine or a difficult transition can make bedtime feel harder. Every child is different; look at the context rather than a single difficult night.',
          reviewerLabel: 'Expert team',
          reviewerStatusNote: 'Illustrative library entry · review details pending',
          understanding:
              'A change in routine or a difficult transition can make bedtime feel harder. Every child is different; look at the context rather than a single difficult night.',
          whatYouCanTry: <String>[
            'Keep the order of your evening routine familiar.',
            'Notice what happens before bedtime and record any useful observations.',
          ],
          whenToSeekCare:
              'Discuss ongoing concerns or major changes in sleep with your pediatrician.',
          meTooCount: 24,
        ),
        ExpertAnswerItem(
          answerId: 'ans_try_new_foods',
          topic: ExpertTopic.feeding,
          topicLabel: 'Feeding & nutrition',
          question: 'How can I encourage my child to try new foods?',
          previewExcerpt:
              'Mealtimes can be an opportunity to explore food without turning eating into a performance. Children may need time to become familiar with a new food.',
          reviewerLabel: 'Mentor answer',
          reviewerStatusNote: 'Illustrative library entry · review details pending',
          understanding:
              'Repeated gentle exposure without pressure lets children warm up to unfamiliar smells and textures at their own pace.',
          whatYouCanTry: <String>[
            'Serve one familiar food alongside a small taste of something new.',
            'Let your child touch or smell the food without coaxing bites.',
          ],
          whenToSeekCare:
              'Consult your pediatrician if gagging persists on soft foods or weight gain slows.',
          meTooCount: 18,
        ),
        ExpertAnswerItem(
          answerId: 'ans_evening_tantrums',
          topic: ExpertTopic.behaviour,
          topicLabel: 'Behaviour & feelings',
          question: 'Why are tantrums stronger right before dinner?',
          previewExcerpt:
              'Late afternoon combines hunger, sensory tiredness, and transition fatigue, reducing your child’s frustration buffer.',
          reviewerLabel: 'Expert team',
          reviewerStatusNote: 'Illustrative library entry · review details pending',
          understanding:
              'Late afternoon combines hunger, sensory tiredness, and transition fatigue. Behaviour struggles often mirror body tiredness.',
          whatYouCanTry: <String>[
            'Offer an early small snack and calm quiet play before evening chores.',
            'Keep instructions short and stay nearby while emotions pass.',
          ],
          whenToSeekCare:
              'Speak with your pediatrician if frequent distress interferes with sleep, eating, or safety.',
          meTooCount: 19,
        ),
        ExpertAnswerItem(
          answerId: 'ans_parent_overwhelm',
          topic: ExpertTopic.wellbeing,
          topicLabel: 'Parent wellbeing',
          question: 'How do I stay calm when nothing seems to soothe crying?',
          previewExcerpt:
              'Short moments of overwhelm are a normal human signal that your own nervous system needs a pause too.',
          reviewerLabel: 'Mentor answer',
          reviewerStatusNote: 'Illustrative library entry · review details pending',
          understanding:
              'Persistent crying activates stress reflexes in every caregiver. Pausing briefly protects both you and your child.',
          whatYouCanTry: <String>[
            'Place your child safely on their back in the crib for 2 minutes if needed.',
            'Step back, breathe out slowly, and swap turns with another caregiver when available.',
          ],
          whenToSeekCare:
              'If you feel persistently sad, panicked, or unsafe, reach out promptly to your doctor or local support line.',
          meTooCount: 31,
        ),
      ];
}
