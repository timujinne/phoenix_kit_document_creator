# PR #67 — review record (Mistral Vibe)

**Commit reviewed:** merge `137fc47` (PR #67, merged 2026-12-01) plus the
lock-carrying commits it merged: `99f7f80` (db_connection 2.10.3, advisory
EEF-CVE-2026-133555), `eb23b44` (mdex 0.15.0, mdex_native 0.3.5, lazy_html
0.1.16), `4716213` ("Lib upgrades").
**CODEX_REVIEW.md** in this directory is Codex's record; this is mine.

## What was verified

- Lock-only change: `git diff 4716213 137fc47 --stat` shows the merge itself
  adds only `CODEX_REVIEW.md`; every other line is `mix.lock`.
- The locked versions match the review record and the advisories:
  `db_connection` 2.10.3, `mdex` 0.15.0, `mdex_native` 0.3.5, `lazy_html`
  0.1.16 in the current `mix.lock`; `phoenix_kit` 3.10.0.
- The surrounding `4716213` "Lib upgrades" are patch/minor only
  (phoenix_kit 3.8.0 → 3.10.0, leaf 0.13.2 → 0.13.7, phoenix_kit_projects
  0.35.0 → 0.36.0, hackney 4.12.4 → 4.12.5, wax_ 0.7.0 → 0.7.1, fresco
  0.17.0 → 0.17.1, webtransport 0.5.13 → 0.5.14, phoenix_live_gantt
  0.4.0 → 0.5.0, phoenix_kit_templates 0.2.5 → 0.2.6, plus the security pins
  above). No major jumps, no downgrades.
- `mix hex.audit`: "No retired or security advisory packages found."
- `mix deps.unlock --check-unused`: clean.
- mdex arrives transitively through core (markdown rendering); the package
  declares `rustler` as optional only for a source build of `mdex_native`,
  unchanged by 0.3.5. No code path in this module calls mdex directly.
- Full gate after the review's other fixes (PR #66 record): `mix precommit`
  exit 0, 1147 tests, 0 failures, 1 skipped.

## Findings

- None blocking. The change is lock-only and the advisories are addressed by
  the pinned versions.
- NITPICK (not changed): this directory carries only review files, no
  `README.md` PR summary — same as several other doc-only merges; left as the
  merger shaped it.
