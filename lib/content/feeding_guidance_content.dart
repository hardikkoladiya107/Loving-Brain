/// Reviewed non-diagnostic age-appropriate food ideas and feeding guidance
/// aligned with LovingBrain MVP Phase B specifications.
class FeedingIdeaItem {
  const FeedingIdeaItem({
    required this.title,
    required this.textureNote,
    required this.tip,
  });

  final String title;
  final String textureNote;
  final String tip;
}

class FeedingHelpTopic {
  const FeedingHelpTopic({
    required this.id,
    required this.title,
    required this.summary,
    required this.steps,
    required this.whenToCheckDoctor,
  });

  final String id;
  final String title;
  final String summary;
  final List<String> steps;
  final String whenToCheckDoctor;
}

class FeedingGuidanceContent {
  FeedingGuidanceContent._();

  static const String guidanceDisclaimer =
      'These suggestions are general feeding ideas to support everyday routines, not a diagnosis or required meal plan.';

  static List<FeedingIdeaItem> ideasForAgeMonths(int? ageMonths) {
    final int months = ageMonths ?? 8;
    if (months < 6) {
      return const <FeedingIdeaItem>[
        FeedingIdeaItem(
          title: 'Breast milk or formula on demand',
          textureNote: '0–5 months · Milk only',
          tip:
              'Watch early hunger cues like rooting, hand-to-mouth movements, and alertness before full crying.',
        ),
        FeedingIdeaItem(
          title: 'Responsive paced bottle feeds',
          textureNote: 'Calm upright posture',
          tip:
              'Pause every few minutes for gentle burping and let your baby set the pace.',
        ),
        FeedingIdeaItem(
          title: 'Preparing for 6 months',
          textureNote: 'Readiness signs',
          tip:
              'Look for steady head control, sitting with minimal support, and curiosity when you eat.',
        ),
      ];
    }
    if (months < 9) {
      return const <FeedingIdeaItem>[
        FeedingIdeaItem(
          title: 'Soft rice & yellow moong dal mash',
          textureNote: '6–8 months · Smooth or soft-mashed',
          tip:
              'Offer 1–2 teaspoons after a milk feed when your baby is calm and alert.',
        ),
        FeedingIdeaItem(
          title: 'Steamed mashed banana or apple puree',
          textureNote: 'No added sugar or honey under 1 year',
          tip:
              'Let your baby touch or spoon-explore a little at their own pace.',
        ),
        FeedingIdeaItem(
          title: 'Ragi porridge or soft idli pieces soaked in dal',
          textureNote: 'Iron-rich everyday options',
          tip:
              'Introduce one single food at a time over a few days so changes are easy to notice.',
        ),
      ];
    }
    if (months < 12) {
      return const <FeedingIdeaItem>[
        FeedingIdeaItem(
          title: 'Lumpy khichdi with soft vegetables',
          textureNote: '9–11 months · Minced & soft finger foods',
          tip:
              'Slightly thicker textures now help practise chewing even before molars erupt.',
        ),
        FeedingIdeaItem(
          title: 'Soft idli, dosa strips, or steamed sweet potato',
          textureNote: 'Easy pincer-grasp pieces',
          tip:
              'Offer soft pea-sized or finger-length pieces they can pick up safely.',
        ),
        FeedingIdeaItem(
          title: 'Plain curd or egg yolk scrambled soft',
          textureNote: 'Alongside breast milk / formula',
          tip:
              'Wait 15–20 minutes after waking or play when curiosity is high.',
        ),
      ];
    }
    return const <FeedingIdeaItem>[
      FeedingIdeaItem(
        title: 'Modified family meals (dal-rice, soft chapati, veggie mash)',
        textureNote: '12+ months · Low salt & mild spice',
        tip:
            'Keep a steady meal and snack rhythm rather than chasing every bite.',
      ),
      FeedingIdeaItem(
        title: 'Fruit cubes, boiled sprouts mash, or paneer strips',
        textureNote: 'Cut small & soft to avoid choking',
        tip:
            'Offer a familiar favourite alongside a tiny taste of something new.',
      ),
      FeedingIdeaItem(
        title: 'Small open-cup sips of water with meals',
        textureNote: 'Avoid sugary drinks and heavy snacks right before dinner',
        tip:
            'Toddlers naturally eat more on some days and less on others across the week.',
      ),
    ];
  }

  static const List<FeedingHelpTopic> helpTopics = <FeedingHelpTopic>[
    FeedingHelpTopic(
      id: 'not_eating_well',
      title: 'My baby is not eating well',
      summary:
          'Appetite fluctuates daily with teething, growth pauses, tiredness, or mild tiredness.',
      steps: <String>[
        'Keep mealtimes low-pressure for 15–20 minutes without forcing extra bites.',
        'Check spacing: if a heavy milk feed happened shortly before solids, offer food slightly later when comfortably hungry.',
        'Stick to 1–2 gentle options with at least one familiar comfort food on the plate.',
      ],
      whenToCheckDoctor:
          'Speak with your pediatrician if feeding drops sharply across several days, wet nappies decrease noticeably, or vomiting/fever appear.',
    ),
    FeedingHelpTopic(
      id: 'getting_enough',
      title: 'Is my baby getting enough?',
      summary:
          'Wet nappies, steady energy when awake, and growth checks over weeks tell more than a single feed.',
      steps: <String>[
        'Track roughly 6+ wet nappies across 24 hours for young babies as a helpful hydration sign.',
        'Follow responsive hunger and fullness cues — turning away or sealing lips usually means they have had enough.',
        'Use saved feeding updates before clinic check-ups to review patterns together.',
      ],
      whenToCheckDoctor:
          'Check promptly with a clinician if wet nappies drop sharply, baby seems unusually sleepy/lethargic, or weight gain concerns arise.',
    ),
    FeedingHelpTopic(
      id: 'introducing_foods',
      title: 'Introducing new foods',
      summary:
          'Around 6 months (when sitting with support and showing head control), slow texture progression builds comfort.',
      steps: <String>[
        'Start once daily after a calm milk feed using thin, smooth mashes and gradually add gentle lumps.',
        'Avoid added salt, sugar, and honey before 12 months; stay close and upright while eating.',
        'Do not worry if a new flavour takes several calm tries before acceptance.',
      ],
      whenToCheckDoctor:
          'Seek immediate medical care for breathing difficulty, facial/lip swelling, hives, or repeated vomiting after a new food.',
    ),
  ];
}
