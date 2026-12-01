# PR #66 — follow-up: how each review finding was resolved

- **BUG - MEDIUM — spurious silent refresh on a visible event without a
  preceding hidden** (`lastHidden = 0` in the hook): fixed in
  `priv/static/assets/phoenix_kit_document_creator.js` by initializing
  `lastHidden = Date.now()` at `mounted`. Locked by the new
  `test/js/page_hook.test.cjs` case "a visible event with no preceding hidden
  does not click the refresh button" (fails against the old init: the fake
  clock starts at 1000000, so `Date.now() - 0 > 3000`).
- **IMPROVEMENT - MEDIUM — admin-only bundle shipped on every page**: the
  `js_sources/0` entry now carries `scope: :admin, hooks:
  ["PhoenixKitDocumentCreatorPage"]`. Verified safe across the whole pin range:
  core ≥ 3.10 stubs the hook and loads the admin bundle on first mount (all
  `push_event`s are click-triggered, so none is dropped), core 3.5.0–3.9
  ignores the extra keys and loads the bundle publicly as before
  (`normalize_entry/1` pattern-matches a map subset — checked the 3.5.0 Hex
  tarball). Locked by the extended assertion in
  `test/integration/module_callbacks_test.exs`; `AGENTS.md` and the CHANGELOG
  Unreleased entry reworded.
- **IMPROVEMENT - MEDIUM — dead `Code.ensure_loaded?/1` guards left by
  `ecc4c14`**: removed from `documents.ex` (×3) and `taxonomy.ex` (×2); both
  target modules (`PhoenixKit.PubSubHelper`, `PhoenixKit.Modules.Languages`)
  exist in core 3.5.0 (verified against the 3.5.0 tarball). The runtime
  rescue/catch layers were kept untouched. Credo's `PreferImplicitTry` applied
  after unwrapping (`list_enabled_languages/0`, `default_language_code/0`).
- **NITPICKs** (compile-time node lookup / test-glob in `js_hooks_test.exs`;
  the DB-less assertion living in the integration file): recorded in
  `MISTRAL_REVIEW.md`, deliberately not changed.

Gate after the fixes: `mix precommit` exit 0 — 1147 tests, 0 failures,
1 skipped; credo/dialyzer/hex.audit/format clean.
