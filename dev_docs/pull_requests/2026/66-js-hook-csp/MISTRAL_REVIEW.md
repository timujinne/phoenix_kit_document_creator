# PR #66 — review record (Mistral Vibe)

**Commit reviewed:** `7eb0147` (11 files, +533/−61). Merged 2026-11-26.
**Gate after this review's fixes:** `mix precommit` clean — compile
`--warnings-as-errors`, `deps.unlock --check-unused`, `hex.audit` (no
advisories/retired), `format --check-formatted`, `credo --strict`, dialyzer,
`mix test --warnings-as-errors`: 1147 tests, 0 failures, 1 skipped (the live
Google integration test).

## Verified sound

- `js_sources/0` matches core's callback contract (`app`/`file`/`global`, the
  bundle resolved via `:code.priv_dir/1`); the hook name is namespaced because
  the fold into `window.PhoenixKitHooks` is last-write-wins.
- The feature detection in `Web.CSP` is **required, not leftover**: core's
  `PhoenixKitWeb.CSP` ships only from 3.10.0 (2026-11-28), above this module's
  floor 3.5.0 — checked the actual `phoenix_kit-3.5.0` Hex tarball (no `csp.ex`)
  and the locked 3.10.0 (has it). The `ecc4c14` floor bump does not obsolete it.
- Every `push_event("open-url" | "download-pdf")` call site is a user-triggered
  `handle_event/3` clause (`new_template`, `new_blank_document`,
  `modal_create_blank`, `modal_create_from_template`, `export_pdf`); nothing is
  pushed at mount, so the hook never misses a first event.
- No inline `<script>`/`<style>` or inline handler remains anywhere in `lib/`
  (grep + the new lint test). The hook's `destroyed/0` removes the
  `visibilitychange` listener; `handleEvent` registrations are per-instance and
  cleaned up by LiveView.
- The CSP lint test's self-test (a tag closing on a later line, a tag in a
  string) passes, so the scan is not vacuous.

## Findings

- **BUG - MEDIUM (fixed):** the hook initialized `lastHidden = 0`. A
  `visibilitychange`→`visible` arriving with no preceding `hidden` after a
  remount (the hook element re-created while the tab was away, or a browser
  firing an initial event) computed `Date.now() - 0 > 3000` as true and clicked
  the silent-refresh button spuriously. Fixed by initializing
  `lastHidden = Date.now()` in `mounted`
  (`priv/static/assets/phoenix_kit_document_creator.js`); a new
  `test/js/page_hook.test.cjs` case locks it ("a visible event with no
  preceding hidden does not click the refresh button").
- **IMPROVEMENT - MEDIUM (fixed):** the `js_sources/0` entry was public-scope,
  so an admin-only bundle shipped in `phoenix_kit_modules.js`, which every public
  page loads. The entry now declares `scope: :admin, hooks:
  ["PhoenixKitDocumentCreatorPage"]` (`lib/phoenix_kit_document_creator.ex`): on
  core ≥ 3.10 the compiler folds the bundle into the admin bundle behind a stub
  that loads it on the hook's first mount — safe here because every `push_event`
  the hook handles is click-triggered, so none is sent in the load window; on
  core 3.5.0–3.9 `normalize_entry/1` matches a map subset and ignores the extra
  keys (verified against the 3.5.0 tarball), loading the bundle publicly exactly
  as before. The `module_callbacks_test.exs` assertion now locks
  `scope: :admin` and the hook list. `AGENTS.md` and the CHANGELOG entry
  reworded to match.
- **IMPROVEMENT - MEDIUM (fixed, leftover of `ecc4c14`):** five dead
  `Code.ensure_loaded?/1` guards remained in `lib/` —
  `PhoenixKit.PubSubHelper` in `documents.ex` (`broadcast_files_changed/0`) and
  `taxonomy.ex` (`subscribe/0`, `broadcast/2`), `PhoenixKit.Modules.Languages`
  in `documents.ex` (`list_enabled_languages/0`, `default_language_code/0`).
  Both modules ship in core 3.5.0 (verified against the 3.5.0 tarball), so under
  the `>= 3.5.0 and < 4.0.0` pin the guards could never be false — `ecc4c14`
  removed the test-side detection but not these. Removed; the inner
  rescue/catch (registry or DB unavailability — a runtime concern, not module
  existence) is kept unchanged.
- **NITPICK (not changed):** `test/js_hooks_test.exs` resolves the node binary
  and the `test/js/*.test.cjs` glob at compile time, so a node installed after
  the last compile is not picked up until the next one. Harmless in CI, where
  the image is fixed; noted so nobody "fixes" it by shelling out per run.
- **NITPICK (not changed):** the `js_sources/0` assertion lives in
  `test/integration/module_callbacks_test.exs` (a `DataCase`, tagged
  `:integration`) although it needs no database — pre-existing placement, kept.

## Out of scope, checked and fine

`ProjectDocumentsLive`'s `on_mount(PhoenixKitDocumentCreator.Web.CSP)` restores
the nonce only when the parent handed one over in the session (core ≥ 3.10);
on the floor core it is a no-op by design, matching the module's claim.
