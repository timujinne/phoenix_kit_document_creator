defmodule PhoenixKitDocumentCreator.Web.CSP do
  @moduledoc """
  The host's Content-Security-Policy nonce, read from core's
  `PhoenixKitWeb.CSP` when the installed core has it.

  Core gained `PhoenixKitWeb.CSP` after this module's core floor, so every
  call here is feature-detected: on an older core `nonce/1` is `nil` (HEEx
  renders no attribute), `attr/1` is `""` and the `on_mount` does nothing.
  Nothing else in this module calls `PhoenixKitWeb.CSP` directly.

  The module renders no inline `<script>` or `<style>` today (the documents
  page's JS is a hook, shipped through `js_sources/0`). One added later takes
  the nonce from here:

      <style nonce={PhoenixKitDocumentCreator.Web.CSP.nonce(:style)}>
      "<style\#{PhoenixKitDocumentCreator.Web.CSP.attr(:style)}>…</style>"

  `ProjectDocumentsLive` is rendered by the projects hub with `live_render/3`,
  a process of its own on bare `Phoenix.LiveView`: its
  `on_mount(PhoenixKitDocumentCreator.Web.CSP)` restores the nonce the parent
  handed over in the session, for the core components it renders.

  Inline event handlers (`onclick="…"`) cannot take a nonce: the module
  renders none. `test/phoenix_kit_document_creator/web/csp_inline_tags_test.exs`
  enforces both rules.
  """

  @core PhoenixKitWeb.CSP

  @type kind :: :script | :style

  @doc "The page's nonce for `kind`, or `nil` (none set, or a core without CSP support)."
  @spec nonce(kind) :: String.t() | nil
  def nonce(kind) when kind in [:script, :style], do: core(:nonce, [kind], nil)

  @doc ~S' nonce="…" (with the leading space) for a tag written as a string, or "".'
  @spec attr(kind) :: String.t()
  def attr(kind) when kind in [:script, :style] do
    case nonce(kind) do
      value when is_binary(value) and value != "" -> ~s( nonce="#{Plug.HTML.html_escape(value)}")
      _ -> ""
    end
  end

  @doc false
  def on_mount(_arg, params, session, socket) do
    core(:on_mount, [:default, params, session, socket], {:cont, socket})
  end

  # The one call into core: `apply/3`, because the published core has no such
  # module and a direct call would not pass the compiler or dialyzer there.
  defp core(function, args, default) do
    if Code.ensure_loaded?(@core) and function_exported?(@core, function, length(args)) do
      apply(@core, function, args)
    else
      default
    end
  end
end
