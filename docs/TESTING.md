# 1.5.0 testing guide

Use public 1.5.0 build 21 for shared testing. The 160-test suite includes nested
repeats, drag-and-drop sequencing, keyboard-safe saving, sound assignment and
preset backup/restore. For a device smoke test, start a two-interval routine, lock
the screen, and check both end sounds and the completed state after unlocking.

The 1.4.4 build 20 154-test suite covers drag
alignment, in-place replacement with confirmation, and English and pinyin initials.

The 1.4.3 build 18 suite covers collapsed
drag rows, explicit draft saving, timing across resume and undo/redo, timed draft
backups, and ordering cardio before or after strength by activity time.

Local 1.4.2 build 15 (2026-10-31): 152 tests pass with clean analysis/formatting.
Added coverage: today's outlined chip for training/rest/skip; just-closed-round
rollover/undo/redo; actual handle drag, draft persistence/resume and controller
ownership; transactional plan ordering; empty-template save/log-only/cancel in
English/Chinese on 360 px screens at 1.6× text; template write rollback/no overwrite;
date/variant-safe exercise history, raw text loads and one-shot fill after copying;
native calendar nutrition rendering. That local build is superseded by public build 16.

Historical 1.4.1 build 14 testing: added bilingual ingredient-table
tests cover separate P/C/F/kcal/mineral cells, unknown versus zero, preserved
manual subtotals/daily totals, escaped Markdown, clipboard output, read-only
rendering and narrow screens with 1.6× text. Full suite: 135 tests.

Previous local build 13: all 131 automated tests passed, with clean static analysis and
formatting. Added bilingual regression tests cover completed/rest/skipped day
labels and hidden inactive controls; equal-width shortcuts and 8 px gaps;
goal/limit food-equivalent wording, USDA conversions, unknown intake and
met/exceeded targets. Narrow-screen 1.6× text regression also passes.
Those changes are included in 1.4.1; the old public build 12 remains unchanged.

Historical 1.4.0 build 12 validation: previous local build 11
has the same features. The 119-test suite covers backup safety, migration and
bilingual input flows. Historical 1.3.0 validation remains below for reference.

[简体中文](TESTING.zh-CN.md)

Version 1.3.0 (build 10) adds historical fitness correction, implicit rest and a
04:00 journal cutoff, including local build 8/9's docs and changelog.
The old v1.2.0 APK and tag are preserved. See RELEASE.md for release validation.
Added coverage includes legacy-date migration, 04:00 boundary and pinned editors,
historical action replacement/rollback, duplicate-day protection, stale revisions,
closed rounds, current-round rollover/undo/redo, start overrides and bilingual forms.

## Journal-date regression checklist (build 9)

- At 03:59, default strength, cardio, PR, nutrition/body and Today dates are
  yesterday; at 04:00 they are today. Verify foreground refresh and app resume.
- A calendar-selected date and an already-open editor never shift implicitly.
- Backfill training, then change it to rest/skip and back again. Later sessions,
  meals, body data and independent manual PR must remain unchanged.
- Verify occupied slots cannot be duplicated, cancelled edits preserve records,
  live progress recalculates, closed rounds remain closed and partial drafts resume.
- Blank past dates show rest without creating executions or consuming rest slots.
- Upgrade an old database: old 02:00 entries must retain their old date.

Install the official release APK over an
existing installation rather than uninstalling or clearing data. A fresh install
starts without private logs. Local 1.4.0 build 11 now supports full backup/restore.

## Local 1.4.0 validation checklist

119 tests, analysis and formatting checks pass for local build 11. The existing
emulator upgrades in place; system-picker backup saving was verified without
requesting storage/network permissions. See RELEASE.md for APK details.

- Save a full backup using the system document picker, cancel restore, and verify
  no records change. Restore a valid file only after confirming replacement.
- Invalid JSON/schema/type, duplicate keys and broken foreign keys must leave
  the original database unchanged. Full backup preserves drafts/undo/settings.
- Export an inclusive range; Body off must omit measurements and sleep entirely.
- Record overnight sleep, then edit/delete it without touching measurements.
- Enter `20+2.5*2` kg and `16/2` reps with RIR `~2–3`, add a set feeling, leave,
  resume and save. No variant preset may appear. Legacy numeric RIR stays readable.
- Add two preset ingredients in the '+' meal dialog using expression amounts,
  add a note, save one meal; cancellation creates no partial row. Check labels'
  kcal, optional extras, manual totals and later preset changes.
- Check narrow bilingual layouts, one-row Fitness shortcuts, next-day reference
  wording after completion and text-weight selector height. Copied nutrition must
  be escaped Markdown with zero/unknown preserved and numbers at most 4 decimals.

## Automated validation

96 tests pass locally. Analysis and Dart formatting checks are clean. Coverage
includes additive schema migrations; exercise variants and PR snapshots; daily
reviews; cycle restart/undo/redo; draft persistence and one-shot set filling;
previous-record templates; food references and custom units; unknown versus zero
nutrients; daily overrides; manual energy; extra-nutrient target modes; quick-food
cancellation/date/precision; bilingual offline manuals; and all main screens at
360×800 with 1.6× English/Chinese text.

Historical 1.2.0 APK smoke checks confirmed in-place build 6→7 upgrade, matching signing
identity, versionCode 7, no Internet permission, both bundled manuals, the
quick-food picker, rounded summaries and preservation of existing food/body data.

## Suggested friend-testing checklist

- Choose a plan, edit a day and select Push 2 as the first recorded day.
- Record a partial set, leave and resume; complete it and edit the saved workout.
- Manually change a lower set, then edit the first set; verify protected values.
- Record rest, attempt another daily action, undo and restore it.
- Add an exercise variant and confirm the original preset/history is unchanged.
- Track one PR, add/delete a manual value and record an independent cardio entry.
- Restart an interrupted cycle and reuse the previous matching day's record.
- Write and save a daily review; copy Today and a historical Calendar day.
- Add a text-only meal, then fill nutrients and override/restore daily totals.
- Quick-add a built-in and custom food using a fractional amount. Test cancel,
  search with no results and a past selected date; inspect the calculated values.
- Create a label-based bottle/portion preset. Change kJ, kcal and P/C/F, checking
  that manual energy remains until automatic estimation is re-enabled.
- Set sodium to a limit and another optional nutrient to a minimum; leave some
  values unknown and confirm the partial-total warning rather than a false zero.
- Record only weight on one date and another metric on a different date; inspect
  their curves and verify missing measurements are not fabricated.
- Open Settings → User manual. Expand sections, copy text and switch languages
  while the phone is offline; repeat with large system text and the keyboard.
- On local build 8, open Settings → Changelog and expand older versions. Verify
  automatic English/Chinese/system language matching and readable large text.
- Close/reopen the app and verify saved records and language preference remain.

## Reporting

Use GitHub Issues. Include app build, Android/device version, app language,
minimal steps, expected/actual result and a redacted screenshot if helpful.
Use synthetic examples and never upload private databases or health records.
The English and Chinese manuals in `docs/` are also available offline in Settings.
