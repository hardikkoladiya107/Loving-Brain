import 'package:loving_brain/core/app_locale.dart';
import 'package:loving_brain/generated/locale_keys.g.dart';
import 'package:loving_brain/model/care_partner_models.dart';

/// Structured 0-3 program catalog supporting Clinic Care Pass full unlock
/// and Direct Parent free preview + locked module gating.
class ProgramsCatalog {
  ProgramsCatalog._();

  static const String foundationsProgramId = 'foundations_newborn_lactation';
  static const String growthProgramId = 'growth_sleep_routine';
  static const String sleepResetProgramId = 'sleep_reset_6w';

  static List<ProgramCatalogItem> get allPrograms => <ProgramCatalogItem>[
    ProgramCatalogItem(
      programId: foundationsProgramId,
      title: AppLocale.trStatic(
        LocaleKeys.pcFoundationsTitle,
        'Foundations: Newborn & Lactation',
      ),
      subtitle: AppLocale.trStatic(
        LocaleKeys.pcFoundationsSubtitle,
        'Gentle feeding rhythms, latch comfort, and fourth-trimester cues.',
      ),
      ageBand: AppLocale.trStatic(LocaleKeys.pcAge0to6, '0-6 months'),
      freePreviewCount: 3,
      modules: <ProgramModuleItem>[
        ProgramModuleItem(
          moduleId: 'fnl_m1',
          title: AppLocale.trStatic(
            LocaleKeys.pcF1Title,
            'Early feeding cues before crying',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinRead,
            '5 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcF1Sum,
            'Spot subtle rooting, hand-to-mouth, and alertness cues so feeds start calmly.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcF1K1,
              'Respond at early stirring or rooting cues before distress peaks.',
            ),
            AppLocale.trStatic(
              LocaleKeys.pcF1K2,
              'Pause for skin-to-skin calm when baby seems overwhelmed.',
            ),
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m2',
          title: AppLocale.trStatic(
            LocaleKeys.pcF2Title,
            'Comfortable latch & positioning check',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinRead,
            '6 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcF2Sum,
            'Simple posture adjustments that protect parent shoulders and support deeper latch.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcF2K1,
              'Bring baby to chest height with pillows rather than leaning forward.',
            ),
            AppLocale.trStatic(
              LocaleKeys.pcF2K2,
              'Watch for relaxed cheeks and steady swallowing rhythms.',
            ),
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m3',
          title: AppLocale.trStatic(
            LocaleKeys.pcF3Title,
            'Cluster feeding & evening unsettled hours',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinRead,
            '5 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcF3Sum,
            'Understand normal evening cluster feeds and when to share a feeding note with your doctor.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcF3K1,
              'Track wet diapers and steady weight checks with your pediatrician.',
            ),
            AppLocale.trStatic(
              LocaleKeys.pcF3K2,
              'Alternate soothing and feeding turns with your support partner.',
            ),
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m4',
          title: AppLocale.trStatic(
            LocaleKeys.pcF4Title,
            'Day-night rhythm & gentle light exposure',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinRead,
            '6 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcF4Sum,
            'Use natural morning light and quiet night feeds to help circadian rhythm mature.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcF4K1,
              'Keep daytime wakes bright and interactive.',
            ),
            AppLocale.trStatic(
              LocaleKeys.pcF4K2,
              'Keep night feeds dim, slow, and predictable.',
            ),
          ],
          isFreePreview: false,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m5',
          title: AppLocale.trStatic(
            LocaleKeys.pcF5Title,
            'Preparing feeding questions for your OPD visit',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur4MinRead,
            '4 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcF5Sum,
            'Organize wet-diaper, feed frequency, and comfort notes before seeing your pediatrician.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcF5K1,
              'Use Pre-OPD Brief to summarize 3 quick observations before the visit.',
            ),
          ],
          isFreePreview: false,
        ),
      ],
    ),
    ProgramCatalogItem(
      programId: growthProgramId,
      title: AppLocale.trStatic(
        LocaleKeys.pcGrowthTitle,
        'Growth: Sleep & Routine',
      ),
      subtitle: AppLocale.trStatic(
        LocaleKeys.pcGrowthSubtitle,
        'Age-attuned nap windows, calming transitions, and predictable bedtimes.',
      ),
      ageBand: AppLocale.trStatic(LocaleKeys.pcAge3to36, '3-36 months'),
      freePreviewCount: 2,
      modules: <ProgramModuleItem>[
        ProgramModuleItem(
          moduleId: 'gsr_m1',
          title: AppLocale.trStatic(
            LocaleKeys.pcG1Title,
            'Reading sleep pressure vs. overtired cues',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinRead,
            '5 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcG1Sum,
            'Learn the narrow sweet spot before overtiredness makes settling harder.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcG1K1,
              'Watch for brief zoning out or slower play as early wind-down cues.',
            ),
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m2',
          title: AppLocale.trStatic(
            LocaleKeys.pcG2Title,
            'A 15-minute predictable wind-down ritual',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinRead,
            '5 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcG2Sum,
            'Build a repeatable three-step bridge from active play to sleep.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcG2K1,
              'Keep the same final 3 cues (dim lights, feed/milk, calm song or story).',
            ),
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m3',
          title: AppLocale.trStatic(
            LocaleKeys.pcG3Title,
            'Handling nap transitions without evening meltdowns',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinRead,
            '6 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcG3Sum,
            'Bridge short-nap days with earlier bedtime instead of stretching awake windows.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcG3K1,
              'Pull bedtime 20-30 minutes earlier after short nap days.',
            ),
          ],
          isFreePreview: false,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m4',
          title: AppLocale.trStatic(
            LocaleKeys.pcG4Title,
            'Night waking patterns & calm reassurance',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur6MinRead,
            '6 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcG4Sum,
            'Differentiate normal brief stirrings from genuine hunger or discomfort.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcG4K1,
              'Pause 30 seconds before intervening during light sleep transitions.',
            ),
          ],
          isFreePreview: false,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m5',
          title: AppLocale.trStatic(
            LocaleKeys.pcG5Title,
            'Travel, illness & post-vaccine routine recovery',
          ),
          durationLabel: AppLocale.trStatic(
            LocaleKeys.dur5MinRead,
            '5 min read',
          ),
          summary: AppLocale.trStatic(
            LocaleKeys.pcG5Sum,
            'Keep expectations gentle for 2-3 days after vaccines or routine disruptions.',
          ),
          keyTakeaways: <String>[
            AppLocale.trStatic(
              LocaleKeys.pcG5K1,
              'Return to your usual anchor wake time once your child feels settled.',
            ),
          ],
          isFreePreview: false,
        ),
      ],
    ),
  ];

  static ProgramCatalogItem? byId(String programId) {
    for (final ProgramCatalogItem item in allPrograms) {
      if (item.programId == programId) {
        return item;
      }
    }
    return null;
  }
}
