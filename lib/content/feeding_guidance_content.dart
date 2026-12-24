import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';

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

  static String get guidanceDisclaimer => AppLocale.trStatic(
    LocaleKeys.feedingGuidanceGeneralDisclaimer,
    'These suggestions are general feeding ideas to support everyday routines, not a diagnosis or required meal plan.',
  );

  static List<FeedingIdeaItem> ideasForAgeMonths(int? ageMonths) {
    final int months = ageMonths ?? 8;
    if (months < 6) {
      return <FeedingIdeaItem>[
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleMilkOnDemand,
            'Breast milk or formula on demand',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTex0to5MilkOnly,
            '0–5 months · Milk only',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetail0to5HungerCues,
            'Watch early hunger cues like rooting, hand-to-mouth movements, and alertness before full crying.',
          ),
        ),
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleResponsiveBottle,
            'Responsive paced bottle feeds',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTexCalmUpright,
            'Calm upright posture',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailResponsiveBottle,
            'Pause every few minutes for gentle burping and let your baby set the pace.',
          ),
        ),
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitlePreparing6Months,
            'Preparing for 6 months',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTexReadinessSigns,
            'Readiness signs',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailPreparing6Months,
            'Look for steady head control, sitting with minimal support, and curiosity when you eat.',
          ),
        ),
      ];
    }
    if (months < 9) {
      return <FeedingIdeaItem>[
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleSoftRiceMoong,
            'Soft rice & yellow moong dal mash',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTex6to8Smooth,
            '6–8 months · Smooth or soft-mashed',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailSoftRiceMoong,
            'Offer 1–2 teaspoons after a milk feed when your baby is calm and alert.',
          ),
        ),
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleSteamedBananaApple,
            'Steamed mashed banana or apple puree',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTexNoSugarHoney,
            'No added sugar or honey under 1 year',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailSteamedBananaApple,
            'Let your baby touch or spoon-explore a little at their own pace.',
          ),
        ),
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleRagiSoftIdli,
            'Ragi porridge or soft idli pieces soaked in dal',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTexIronRich,
            'Iron-rich everyday options',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailRagiSoftIdli,
            'Introduce one single food at a time over a few days so changes are easy to notice.',
          ),
        ),
      ];
    }
    if (months < 12) {
      return <FeedingIdeaItem>[
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleLumpyKhichdi,
            'Lumpy khichdi with soft vegetables',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTex9to11Minced,
            '9–11 months · Minced & soft finger foods',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailLumpyKhichdi,
            'Slightly thicker textures now help practise chewing even before molars erupt.',
          ),
        ),
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleIdliDosaSweetPotato,
            'Soft idli, dosa strips, or steamed sweet potato',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTexPincerGrasp,
            'Easy pincer-grasp pieces',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailIdliDosaSweetPotato,
            'Offer soft pea-sized or finger-length pieces they can pick up safely.',
          ),
        ),
        FeedingIdeaItem(
          title: AppLocale.trStatic(
            LocaleKeys.fgTitleCurdEggYolk,
            'Plain curd or egg yolk scrambled soft',
          ),
          textureNote: AppLocale.trStatic(
            LocaleKeys.fgTexAlongsideMilk,
            'Alongside breast milk / formula',
          ),
          tip: AppLocale.trStatic(
            LocaleKeys.fgDetailCurdEggYolk,
            'Wait 15–20 minutes after waking or play when curiosity is high.',
          ),
        ),
      ];
    }
    return <FeedingIdeaItem>[
      FeedingIdeaItem(
        title: AppLocale.trStatic(
          LocaleKeys.fgTitleFamilyMeals12Plus,
          'Modified family meals (dal-rice, soft chapati, veggie mash)',
        ),
        textureNote: AppLocale.trStatic(
          LocaleKeys.fgTex12PlusLowSalt,
          '12+ months · Low salt & mild spice',
        ),
        tip: AppLocale.trStatic(
          LocaleKeys.fgDetailFamilyMeals12Plus,
          'Keep a steady meal and snack rhythm rather than chasing every bite.',
        ),
      ),
      FeedingIdeaItem(
        title: AppLocale.trStatic(
          LocaleKeys.fgTitleFruitCubesPaneer,
          'Fruit cubes, boiled sprouts mash, or paneer strips',
        ),
        textureNote: AppLocale.trStatic(
          LocaleKeys.fgTexAvoidChoking,
          'Cut small & soft to avoid choking',
        ),
        tip: AppLocale.trStatic(
          LocaleKeys.fgDetailFruitCubesPaneer,
          'Offer a familiar favourite alongside a tiny taste of something new.',
        ),
      ),
      FeedingIdeaItem(
        title: AppLocale.trStatic(
          LocaleKeys.fgTitleOpenCupWater,
          'Small open-cup sips of water with meals',
        ),
        textureNote: AppLocale.trStatic(
          LocaleKeys.fgTexAvoidSugaryDrinks,
          'Avoid sugary drinks and heavy snacks right before dinner',
        ),
        tip: AppLocale.trStatic(
          LocaleKeys.fgDetailOpenCupWater,
          'Toddlers naturally eat more on some days and less on others across the week.',
        ),
      ),
    ];
  }

  static List<FeedingHelpTopic> get helpTopics => <FeedingHelpTopic>[
    FeedingHelpTopic(
      id: 'not_eating_well',
      title: AppLocale.trStatic(
        LocaleKeys.fgHelpNotEatingTitle,
        'My baby is not eating well',
      ),
      summary: AppLocale.trStatic(
        LocaleKeys.fgHelpNotEatingWhy,
        'Appetite fluctuates daily with teething, growth pauses, tiredness, or mild tiredness.',
      ),
      steps: <String>[
        AppLocale.trStatic(
          LocaleKeys.fgHelpNotEatingTip1,
          'Keep mealtimes low-pressure for 15–20 minutes without forcing extra bites.',
        ),
        AppLocale.trStatic(
          LocaleKeys.fgHelpNotEatingTip2,
          'Check spacing: if a heavy milk feed happened shortly before solids, offer food slightly later when comfortably hungry.',
        ),
        AppLocale.trStatic(
          LocaleKeys.fgHelpNotEatingTip3,
          'Stick to 1–2 gentle options with at least one familiar comfort food on the plate.',
        ),
      ],
      whenToCheckDoctor: AppLocale.trStatic(
        LocaleKeys.fgHelpNotEatingWarning,
        'Speak with your pediatrician if feeding drops sharply across several days, wet nappies decrease noticeably, or vomiting/fever appear.',
      ),
    ),
    FeedingHelpTopic(
      id: 'getting_enough',
      title: AppLocale.trStatic(
        LocaleKeys.fgHelpGettingEnoughTitle,
        'Is my baby getting enough?',
      ),
      summary: AppLocale.trStatic(
        LocaleKeys.fgHelpGettingEnoughWhy,
        'Wet nappies, steady energy when awake, and growth checks over weeks tell more than a single feed.',
      ),
      steps: <String>[
        AppLocale.trStatic(
          LocaleKeys.fgHelpGettingEnoughTip1,
          'Track roughly 6+ wet nappies across 24 hours for young babies as a helpful hydration sign.',
        ),
        AppLocale.trStatic(
          LocaleKeys.fgHelpGettingEnoughTip2,
          'Follow responsive hunger and fullness cues — turning away or sealing lips usually means they have had enough.',
        ),
        AppLocale.trStatic(
          LocaleKeys.fgHelpGettingEnoughTip3,
          'Use saved feeding updates before clinic check-ups to review patterns together.',
        ),
      ],
      whenToCheckDoctor: AppLocale.trStatic(
        LocaleKeys.fgHelpGettingEnoughWarning,
        'Check promptly with a clinician if wet nappies drop sharply, baby seems unusually sleepy/lethargic, or weight gain concerns arise.',
      ),
    ),
    FeedingHelpTopic(
      id: 'introducing_foods',
      title: AppLocale.trStatic(
        LocaleKeys.fgHelpNewFoodsTitle,
        'Introducing new foods',
      ),
      summary: AppLocale.trStatic(
        LocaleKeys.fgHelpNewFoodsWhy,
        'Around 6 months (when sitting with support and showing head control), slow texture progression builds comfort.',
      ),
      steps: <String>[
        AppLocale.trStatic(
          LocaleKeys.fgHelpNewFoodsTip1,
          'Start once daily after a calm milk feed using thin, smooth mashes and gradually add gentle lumps.',
        ),
        AppLocale.trStatic(
          LocaleKeys.fgHelpNewFoodsTip2,
          'Avoid added salt, sugar, and honey before 12 months; stay close and upright while eating.',
        ),
        AppLocale.trStatic(
          LocaleKeys.fgHelpNewFoodsTip3,
          'Do not worry if a new flavour takes several calm tries before acceptance.',
        ),
      ],
      whenToCheckDoctor: AppLocale.trStatic(
        LocaleKeys.fgHelpNewFoodsWarning,
        'Seek immediate medical care for breathing difficulty, facial/lip swelling, hives, or repeated vomiting after a new food.',
      ),
    ),
  ];
}
