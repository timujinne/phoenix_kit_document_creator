// The documents page hook (`PhoenixKitDocumentCreatorPage`): what the inline
// <script> of `DocumentsLive` did. Run with `node --test test/js/*.test.cjs`
// (also from `mix test`, js_hooks_test.exs).
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

function load() {
  const listeners = {};
  const links = [];
  const document = {
    visibilityState: "visible",
    addEventListener(type, fn) { (listeners[type] = listeners[type] || []).push(fn); },
    removeEventListener(type, fn) { listeners[type] = (listeners[type] || []).filter((f) => f !== fn); },
    createElement(tag) {
      const el = { tag, clicked: 0, removed: false, click() { this.clicked++; }, remove() { this.removed = true; } };
      links.push(el);
      return el;
    },
    body: { appendChild() {} }
  };
  let now = 1000000;
  const window = { document };
  const ctx = vm.createContext({ window, document, Date: { now: () => now } });
  const src = fs.readFileSync(path.join(__dirname, "../../priv/static/assets/phoenix_kit_document_creator.js"), "utf8");
  vm.runInContext(src, ctx);

  const hook = Object.create(window.PhoenixKitDocumentCreatorHooks.PhoenixKitDocumentCreatorPage);
  const events = {};
  hook.el = { clicks: 0, click() { this.clicks++; } };
  hook.handleEvent = (name, fn) => { events[name] = fn; };
  hook.mounted();

  return {
    hook, events, links, document, listeners,
    advance(ms) { now += ms; },
    visibility(state) {
      document.visibilityState = state;
      (listeners.visibilitychange || []).forEach((fn) => fn());
    }
  };
}

test("open-url opens the URL in a new tab through a link it removes again", () => {
  const page = load();
  page.events["open-url"]({ url: "https://docs.example/d/1" });
  assert.equal(page.links.length, 1);
  const a = page.links[0];
  assert.equal(a.tag, "a");
  assert.equal(a.href, "https://docs.example/d/1");
  assert.equal(a.target, "_blank");
  assert.equal(a.rel, "noopener");
  assert.equal(a.clicked, 1);
  assert.equal(a.removed, true);
});

test("download-pdf saves the base64 PDF under its file name", () => {
  const page = load();
  page.events["download-pdf"]({ base64: "QUJD", filename: "offer.pdf" });
  const a = page.links[0];
  assert.equal(a.href, "data:application/pdf;base64,QUJD");
  assert.equal(a.download, "offer.pdf");
  assert.equal(a.clicked, 1);
  assert.equal(a.removed, true);
});

test("a visible event with no preceding hidden does not click the refresh button", () => {
  // The hook element re-created while the tab was away starts with no hidden
  // timestamp; a visible event right after mount must not read as "away
  // longer than AWAY_MS".
  const page = load();
  page.visibility("visible");
  assert.equal(page.hook.el.clicks, 0);
});

test("coming back after more than three seconds clicks the refresh button", () => {
  const page = load();
  page.visibility("hidden");
  page.advance(1000);
  page.visibility("visible");
  assert.equal(page.hook.el.clicks, 0);

  page.visibility("hidden");
  page.advance(3001);
  page.visibility("visible");
  assert.equal(page.hook.el.clicks, 1);
});

test("destroyed removes the visibility listener", () => {
  const page = load();
  page.hook.destroyed();
  page.visibility("hidden");
  page.advance(5000);
  page.visibility("visible");
  assert.equal(page.hook.el.clicks, 0);
  assert.equal((page.listeners.visibilitychange || []).length, 0);
});
