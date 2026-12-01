# PR #66: the documents page as a JS hook, CSP-safe

**Author:** Dmitri Don (with Claude Fable 5.2)
**Status:** Merged as `7eb0147` (2026-11-26); the GitHub PR #66 is no longer
resolvable via the API, so the review is against the merged commit.
**Reviewer:** Mistral Vibe (`MISTRAL_REVIEW.md`)

## Goal

Make the Document Creator admin work under a host Content-Security-Policy
`script-src 'self' 'nonce-…'`: the documents page's inline `<script>`
(`phx:open-url`, `phx:download-pdf`, the visibilitychange silent refresh) is
blocked by such a policy and was never executed on live navigation anyway
(morphdom does not run inserted script tags).

## What was changed

- `priv/static/assets/phoenix_kit_document_creator.js` — new hand-written bundle
  exporting `window.PhoenixKitDocumentCreatorHooks.PhoenixKitDocumentCreatorPage`
  (open-url / download-pdf / return-to-tab refresh).
- `lib/phoenix_kit_document_creator.ex` — new `js_sources/0` declaring the bundle,
  so core's `:phoenix_kit_js_sources` compiler folds it into the host's hooks.
- `lib/phoenix_kit_document_creator/web/documents_live.ex` — the hidden
  `#silent-refresh-btn` carries `phx-hook="PhoenixKitDocumentCreatorPage"`; the
  inline `<script>` is gone.
- `lib/phoenix_kit_document_creator/web/csp.ex` — new `Web.CSP` wrapper that
  feature-detects core's `PhoenixKitWeb.CSP` (which exists only from core 3.10.0,
  above this module's 3.5.0 floor) and restores the nonce for the nested
  `ProjectDocumentsLive` via `on_mount`.
- `lib/phoenix_kit_document_creator/web/project_documents_live.ex` —
  `on_mount(PhoenixKitDocumentCreator.Web.CSP)`.
- Tests: `test/phoenix_kit_document_creator/web/csp_inline_tags_test.exs` (lint:
  no inline tag without a nonce, no inline handler, the JS builds no
  script/style), `test/js_hooks_test.exs` + `test/js/page_hook.test.cjs` (the
  hook's behaviour under `node --test`), a `js_sources/0` callback test in
  `test/integration/module_callbacks_test.exs`.
- `AGENTS.md` / `CHANGELOG.md` updated: the "no JS bundle" non-feature and the
  inline-script landmine/TODO are removed; the CSP rules are documented.

## Host-facing note

A host must recompile so the `:phoenix_kit_js_sources` compiler rebuilds the
vendored JS with this bundle, and its root layout must load it (as
`mix phoenix_kit.install` / `update` set up); without it the three behaviours
(open in new tab, PDF download, refresh on return) do nothing.
