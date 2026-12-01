/*
 * phoenix_kit_document_creator — browser hooks.
 *
 * Hand-written, shipped as it is (no build step). Declared by
 * `PhoenixKitDocumentCreator.js_sources/0`, so core's `:phoenix_kit_js_sources`
 * compiler folds `window.PhoenixKitDocumentCreatorHooks` into the host's
 * `window.PhoenixKitHooks`.
 *
 * PhoenixKitDocumentCreatorPage: the documents page (`DocumentsLive`), mounted
 * on its hidden "silent refresh" button. It used to be an inline <script> in
 * the template, which a Content-Security-Policy without 'unsafe-inline'
 * blocks and which never ran when the page was reached by live navigation.
 *
 *   - "open-url" (push_event): opens the URL in a new tab.
 *   - "download-pdf" (push_event): saves the base64 PDF under its file name.
 *   - when the tab comes back after more than three seconds away (the user
 *     returns from Google Docs), clicks the button, whose `phx-click` asks the
 *     server for a silent refresh.
 */
(function () {
  "use strict";

  var AWAY_MS = 3000;

  function clickLink(attrs) {
    var a = document.createElement("a");
    for (var name in attrs) a[name] = attrs[name];
    document.body.appendChild(a);
    a.click();
    a.remove();
  }

  var Page = {
    mounted: function () {
      var self = this;
      // Start "just hidden": a visible event with no preceding hidden (the
      // element re-created while the tab was away, a browser firing one on
      // load) must not read as "away longer than AWAY_MS" and click.
      var lastHidden = Date.now();

      this.handleEvent("open-url", function (payload) {
        clickLink({ href: payload.url, target: "_blank", rel: "noopener" });
      });

      this.handleEvent("download-pdf", function (payload) {
        clickLink({
          href: "data:application/pdf;base64," + payload.base64,
          download: payload.filename
        });
      });

      this.onVisibility = function () {
        if (document.visibilityState === "hidden") {
          lastHidden = Date.now();
        } else if (document.visibilityState === "visible" && Date.now() - lastHidden > AWAY_MS) {
          self.el.click();
        }
      };
      document.addEventListener("visibilitychange", this.onVisibility);
    },

    destroyed: function () {
      if (this.onVisibility) document.removeEventListener("visibilitychange", this.onVisibility);
    }
  };

  window.PhoenixKitDocumentCreatorHooks = {
    PhoenixKitDocumentCreatorPage: Page
  };
})();
