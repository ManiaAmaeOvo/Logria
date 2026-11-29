# Changelog

[简体中文](CHANGELOG.zh-CN.md)

## 1.5.0 — 2026-11-29 (Android build 21)

- Open the training timer from the top bar for a quick countdown or save
  a named interval for later.
- Drag interval presets and saved routines into a sequence. Set repeats on
  a single interval, a nested loop group, or the whole routine.
- End sounds distinguish intervals and stay consistent across repeats. Choose
  and preview a sound to override automatic assignment.
- The timer advances on Android while the screen is locked. Saved interval
  and routine presets are included in full backups.

## 1.4.4 — 2026-11-28 (Android build 20)

- Collapsed exercise cards follow the touch position when dragged.
- Tap an exercise name to replace it in that slot. The set count stays in place.
  Confirm before clearing any filled set fields.
- Search exercise names, English word initials and Chinese pinyin initials in
  the workout and plan editors. The new exercise action stays above the results.

## 1.4.3 — 2026-11-25 (Android build 18)

- Holding an exercise drag handle collapses the set controls to a name-only list.
- Save Draft keeps the editor open and preserves the current inputs and order.
- New workouts time the interval from the first set edit to Finish. The clock
  continues through draft saves and resumes. Completed duration appears in the
  workout details and daily logs.
- Fitness logs list cardio and strength in activity-time order. A cardio entry's
  time can be set when adding or editing it.

## 1.4.2 — 2026-10-31 (Android build 16)

- Round progress outlines today's recorded slot instead of tomorrow's pending slot.
  At rollover, show the just-finished round until the next journal day; undo/redo updates it.
- Drag exercise handles to reorder workout drafts/edits and day-plan templates.
  Drafts preserve order and input values; plan order is saved transactionally.
- Calendar nutrition uses the same native per-ingredient table as Today, not raw
  Markdown source. Clipboard logs remain escaped Markdown.
- Finishing a new workout on a day with no exercise template offers an explicit
  save-as-day-template choice or log-only save. Existing templates are never overwritten.
- Per-exercise "Use last exercise record" copies the most recent earlier journal-day
  set count, weights and reps for the exact exercise/variant, across plans/rounds.
  Confirm replacement of nonempty inputs; preserve text-load zero/null behavior,
  clear old RIR/feelings and re-enable first-set one-shot filling.

Includes the tested local build 15 with an increased Android build number.
Database schema 7 and backup format 1 are unchanged; older releases are retained.

## 1.4.1 — 2026-10-16 (Android build 14)

- Multi-ingredient meals now show one table row per ingredient with its own P/C/F,
  energy and optional minerals, in Today and copied Markdown. Recorded meal subtotals
  and manual daily totals remain unchanged; ingredient details are never counted twice.
- Ingredient-only mineral columns remain visible even when the meal total was edited.
  Long row labels can be read with a tooltip.

- After today's action, show the next planned day explicitly and hide disabled
  start/rest/skip controls. Keep today's completed workout visible and editable.
- Equal-width Fitness shortcuts with consistent gaps, including narrow/large-text layouts.
- Display-only carbohydrate/protein food equivalents adapt to targets or limits,
  using cooked rice, whole boiled eggs (50 g edible portion) or raw skinless chicken.
  Unknown intake is not zero; estimates are not logged or a combined meal recommendation.

Includes the previously local build 13 fixes. Prior releases and assets remain unchanged.

## 1.4.0 — 2026-10-16 (Android build 12)

- Full, unencrypted JSON backup/restore through Android's system document picker;
  schema/type checks, explicit replacement confirmation and transactional rollback.
- Inclusive date-range JSON analysis export v2 with optional body/sleep data;
  independent from restorable backups. No broad storage or network permissions.
- Sleep intervals, duration and optional notes in Body, Today, Calendar and exports.
- Optional per-set feeling notes, separate from exercise variants and PR identity.
- Free-text RIR (e.g. `~2`, `2–3`), preserving legacy numeric records and drafts.
- Multi-ingredient meal composition via the meal '+' flow, quantity-scaled preset
  snapshots, freeform notes and editable totals. Cancellation leaves no partial meal.
- Bounded +/−/×/÷/parentheses input for numeric fields, retaining numeric storage
  and integer/range validation; invalid arithmetic cannot become a text load.
- Compact one-row Fitness shortcuts; clarify next-pending-day historical reference
  after today's workout; normalize text-load handling selector dimensions.
- Compact nutrition tables in Today and escaped Markdown tables in copied logs,
  retaining zero/unknown distinctions, optional minerals and manual-total labels.
- Additive SQLite schema 7 adds sleep, meal composition and primary text RIR.

Includes local build 11 changes with a higher build number for in-place upgrades.
Legacy orphan workout rows are preserved in a disclosed inert backup archive,
not discarded or counted as completed training/PRs.

## 1.3.0 — 2026-10-07 (Android build 10)

- Backfill/edit a selected date as training, rest or skip from Fitness or Calendar.
  Explicit plan/cycle/day binding prevents duplicate slots; later workout snapshots
  stay unchanged, live progress recalculates and closed rounds are never reopened.
- Unrecorded dates display implicit rest without writing records or consuming
  planned rest slots. Cardio remains independent.
- Device-local journal days run from 04:00 to the next 04:00 across Today, Fitness,
  Nutrition and Body. Explicit calendar selections and existing record dates are
  preserved. Editors pin their selected date; pages refresh at 04:00 and on resume.
- Additive SQLite schema 6 stores explicit cycle/action dates; legacy timestamp-only
  actions retain their original midnight-based date.

- Chinese editions of the README, complete changelog, privacy, food references,
  testing checklist and contribution guide; bilingual navigation links.
- Offline changelog in Settings automatically follows the app's English/Chinese
  language, including system-language resolution and changes while open.
- Includes previously local-only build 8/9 changes in a new release; the
  1.2.0 build 7 release, its assets and tag remain unchanged.

## 1.2.0 — 2026-10-05 (Android build 7)

- Quick-add built-in and custom food presets directly inside the daily Food log,
  with searchable selection, amount preview, date-safe logging and cancellation.
- Nutrition totals, energy conversions, food amounts and copied numeric logs
  display at most four decimals without floating-point tails; stored calculations
  retain precision.
- Complete English and Simplified Chinese user manuals, bundled offline in
  Settings with an independent language switch and published in `docs/`.

- Date-bound daily review notes directly in Today, with explicit save/clear,
  historical calendar markers and inclusion in whole-day clipboard logs.
- Non-destructive training-cycle restart: archive interrupted progress, preserve
  history and other health data, discard unfinished plan-day drafts, and enable
  starting-day selection again. Recorded same-day actions must be undone first.
- One-shot first-set weight/reps filling during the first editing focus session.
  Manually edited lower fields are protected independently; later first-set edits
  do not overwrite them. Drafts retain these flags. RIR is never auto-filled.
- Reuse the last completed same-day-of-plan record as a new workout template,
  including exercises, set count, numeric/text weights, reps and RIR. First-set
  filling is available afresh; replacing an existing draft requires confirmation.
- Additive SQLite schema 4 adds DailyNotes without altering existing records.
- Exercise variant notes create independent reusable presets, with separate names
  and PR series. Editing a plan or workout variant never changes the base preset
  or previous workouts.
- Offline food/meal library with 12 verified USDA SR Legacy reference foods;
  raw/cooked weighing bases are separate. Built-ins are read-only and copyable.
- Custom label-based products and homemade meal presets with a reference amount
  in g, mL, portions, bottles, scoops or bags; entered amounts scale all known
  nutrients. Editing/deleting a preset never changes previously logged snapshots.
- Linked kcal/kJ input (1 kcal = 4.184 kJ). P/C/F initially estimate energy;
  manual energy edits disable estimation until explicitly re-enabled.
- Optional sodium, potassium, calcium, iron and dietary fiber in meals, presets,
  daily overrides and shared logs, with opt-in goal/minimum/limit modes. Unknown
  values are absent, not zero, and partial totals are labeled incomplete.
- Additive schema 5 adds FoodPresets and optional extra-nutrient/quantity snapshot
  fields, preserving older meals, measurements, workout drafts and daily reviews.

Build 7 merges the previously local build 5/6 features into the 1.2.0 release.

## 1.1.0 — 2026-10-04

Reissued as Android build 4, merging the starting-day and undo-recovery additions
into the original 1.1.0 release. The GitHub tag and release APK now refer to build 4;
build 3 remains in Git history at commit `52a7826`.

### Added

- Opt-in exercise tracking, daily maximum-load curves and manual dated PR logs.
- Independent cardio recording/editing/deletion with duration, optional distance
  and notes; included in Today/Calendar logs and clipboard output.
- Common strength exercise presets and quick-pick cardio activities.
- Debounced persistent workout drafts, flushed on back navigation/backgrounding,
  with raw partial input restored on resume. Drafts do not advance training cycles.
- Text weights retain their original label and explicitly map to numeric 0 or
  null (default). Unknown weights are excluded from PR calculations.
- Optional reps/RIR during final recording; empty sets are omitted.
- Manual starting-day selection before an unrecorded cycle's first action, with
  earlier days marked unrecorded rather than fabricated workout/skip logs.
- Persistent recovery of an undone same-day fitness action, including original
  set data, identifiers, timestamps and completed-cycle rollover state.
- Explicit draft discard, preserving previously saved workouts.

### Data compatibility

- Additive database schema 3 preserves previous numeric sets and food records.
- Android build number 4; the development signing identity remains unchanged.
- Drafts are keyed by local date and workout/day. Editing a completed workout
  keeps its saved record unchanged until Save changes is selected.
- PR curves show daily maximum recorded load, not estimated 1RM. Manual records
  remain separate and can be deleted without changing a workout.
- The starting-day override applies to one cycle only. It is blocked by existing
  cycle activity or a current draft. The following cycle starts normally.
- Undo recovery is valid for the same local date and unchanged plan/cycle state.
  Recording a replacement action, changing the start or switching plans invalidates
  it. Cardio remains independent and does not invalidate strength undo recovery.

### Fixed

- Enable SQLite foreign-key enforcement so replacing/deleting exercises also
  deletes their dependent sets instead of leaving orphan rows.

## 1.0.0 — 2026-10-04

First public Android release of Logria, independent of Summa.

### Added

- Offline Drift/SQLite storage for fitness, nutrition and body measurements.
- Editable PPL, PPL × 2 and four-day split plans; custom training days,
  exercise presets, sets, reps, weight and RIR.
- Movable rest days, skipped training, cycle progression, daily action locking
  and undo. Completed workouts appear directly and can be edited.
- Workout history and previous-cycle comparison for the same training day.
- Per-meal text and optional P/C/F/calories, automatic calorie estimates,
  editable daily overrides and independent goal/limit modes.
- Partial body measurements and date-based 30/90-day/all-time trends.
- Today dashboard, full/section clipboard copying and fresh reads before copy.
- Monthly calendar, activity markers, cycle colors and historical-day copying.
- English/Simplified Chinese UI and persisted language selection.
- Original vector icon, adaptive/themed Android launcher icon, refreshed cards
  and inputs, About information, GitHub links and license notices.
- Public JSON export schema (contract only), documentation and automated checks.

### Fixed

- Exercise dialog controller lifetime and template-selection callbacks.
- Repeated daily training/rest actions and workout numeric validation.
- Historical log empty states and cycle attribution at date boundaries.
- Narrow-screen/large-text layout issues discovered during release validation.
- Legacy tests updated for localized labels and stable template keys.

### Release notes

- Database schema 2 preserves version-1 food notes during migration.
- Android build number is 2. The initial APK uses the existing development
  signing certificate for compatibility with earlier test installs; it is not
  a Google Play production-signed release.
- JSON import/export, PR charts, custom body metrics and weight-based nutrition
  templates are not implemented in this release.
