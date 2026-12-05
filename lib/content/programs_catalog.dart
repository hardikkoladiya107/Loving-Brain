import 'package:loving_brain/model/care_partner_models.dart';

/// Structured 0-3 program catalog supporting Clinic Care Pass full unlock
/// and Direct Parent free preview + locked module gating.
class ProgramsCatalog {
  ProgramsCatalog._();

  static const String foundationsProgramId = 'foundations_newborn_lactation';
  static const String growthProgramId = 'growth_sleep_routine';
  static const String sleepResetProgramId = 'sleep_reset_6w';

  static const List<ProgramCatalogItem> allPrograms = <ProgramCatalogItem>[
    ProgramCatalogItem(
      programId: foundationsProgramId,
      title: 'Foundations: Newborn & Lactation',
      subtitle:
          'Gentle feeding rhythms, latch comfort, and fourth-trimester cues.',
      ageBand: '0-6 months',
      freePreviewCount: 3,
      modules: <ProgramModuleItem>[
        ProgramModuleItem(
          moduleId: 'fnl_m1',
          title: 'Early feeding cues before crying',
          durationLabel: '5 min read',
          summary:
              'Spot subtle rooting, hand-to-mouth, and alertness cues so feeds start calmly.',
          keyTakeaways: <String>[
            'Respond at early stirring or rooting cues before distress peaks.',
            'Pause for skin-to-skin calm when baby seems overwhelmed.',
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m2',
          title: 'Comfortable latch & positioning check',
          durationLabel: '6 min read',
          summary:
              'Simple posture adjustments that protect parent shoulders and support deeper latch.',
          keyTakeaways: <String>[
            'Bring baby to chest height with pillows rather than leaning forward.',
            'Watch for relaxed cheeks and steady swallowing rhythms.',
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m3',
          title: 'Cluster feeding & evening unsettled hours',
          durationLabel: '5 min read',
          summary:
              'Understand normal evening cluster feeds and when to share a feeding note with your doctor.',
          keyTakeaways: <String>[
            'Track wet diapers and steady weight checks with your pediatrician.',
            'Alternate soothing and feeding turns with your support partner.',
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m4',
          title: 'Day-night rhythm & gentle light exposure',
          durationLabel: '6 min read',
          summary:
              'Use natural morning light and quiet night feeds to help circadian rhythm mature.',
          keyTakeaways: <String>[
            'Keep daytime wakes bright and interactive.',
            'Keep night feeds dim, slow, and predictable.',
          ],
          isFreePreview: false,
        ),
        ProgramModuleItem(
          moduleId: 'fnl_m5',
          title: 'Preparing feeding questions for your OPD visit',
          durationLabel: '4 min read',
          summary:
              'Organize wet-diaper, feed frequency, and comfort notes before seeing your pediatrician.',
          keyTakeaways: <String>[
            'Use Pre-OPD Brief to summarize 3 quick observations before the visit.',
          ],
          isFreePreview: false,
        ),
      ],
    ),
    ProgramCatalogItem(
      programId: growthProgramId,
      title: 'Growth: Sleep & Routine',
      subtitle:
          'Age-attuned nap windows, calming transitions, and predictable bedtimes.',
      ageBand: '3-36 months',
      freePreviewCount: 2,
      modules: <ProgramModuleItem>[
        ProgramModuleItem(
          moduleId: 'gsr_m1',
          title: 'Reading sleep pressure vs. overtired cues',
          durationLabel: '5 min read',
          summary:
              'Learn the narrow sweet spot before overtiredness makes settling harder.',
          keyTakeaways: <String>[
            'Watch for brief zoning out or slower play as early wind-down cues.',
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m2',
          title: 'A 15-minute predictable wind-down ritual',
          durationLabel: '5 min read',
          summary:
              'Build a repeatable three-step bridge from active play to sleep.',
          keyTakeaways: <String>[
            'Keep the same final 3 cues (dim lights, feed/milk, calm song or story).',
          ],
          isFreePreview: true,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m3',
          title: 'Handling nap transitions without evening meltdowns',
          durationLabel: '6 min read',
          summary:
              'Bridge short-nap days with earlier bedtime instead of stretching awake windows.',
          keyTakeaways: <String>[
            'Pull bedtime 20-30 minutes earlier after short nap days.',
          ],
          isFreePreview: false,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m4',
          title: 'Night waking patterns & calm reassurance',
          durationLabel: '6 min read',
          summary:
              'Differentiate normal brief stirrings from genuine hunger or discomfort.',
          keyTakeaways: <String>[
            'Pause 30 seconds before intervening during light sleep transitions.',
          ],
          isFreePreview: false,
        ),
        ProgramModuleItem(
          moduleId: 'gsr_m5',
          title: 'Travel, illness & post-vaccine routine recovery',
          durationLabel: '5 min read',
          summary:
              'Keep expectations gentle for 2-3 days after vaccines or routine disruptions.',
          keyTakeaways: <String>[
            'Return to your usual anchor wake time once your child feels settled.',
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
