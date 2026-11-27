defmodule PhoenixKitDocumentCreator.Web.CSPInlineTagsTest do
  @moduledoc """
  The module works under a host's nonce Content-Security-Policy: it renders no
  inline `<script>` / `<style>` without the nonce
  (`PhoenixKitDocumentCreator.Web.CSP`; today it renders none at all: the
  documents page's JS is the `PhoenixKitDocumentCreatorPage` hook), no inline
  event handler (no nonce covers an attribute), and its JS creates no
  `<style>` / `<script>`. Modelled on core's `csp_inline_tags_test.exs`.
  """
  use ExUnit.Case, async: true

  alias PhoenixKitDocumentCreator.Web.CSP

  @bundles ~w(phoenix_kit_document_creator.js)
  @doc_heredoc ~r/@(?:moduledoc|doc|typedoc)\s+(?:~[sS])?"""\n.*?\n\s*"""/s

  # No deliberate exemptions: the documents this module produces are Google
  # Docs and PDFs, not HTML it serves. A file that only handles such tags as
  # text would be listed here with the reason.
  @exempt []

  @tag_opening ~r/<(script|style)\b[^>]*>/s

  test "no inline <script> or <style> in lib/ is written without a nonce" do
    offenders =
      for path <- Path.wildcard("lib/**/*.{ex,heex}"),
          path not in @exempt,
          {opening, number} <- tag_openings(path),
          not String.contains?(opening, "src="),
          not (opening =~ "CSP.nonce(" or opening =~ "CSP.attr("),
          do: "#{path}:#{number}"

    assert offenders == [],
           "inline tags without `nonce={PhoenixKitDocumentCreator.Web.CSP.nonce(kind)}`:\n" <>
             Enum.join(offenders, "\n")
  end

  test "the scan sees a tag that closes on a later line, and one in a string" do
    path = Path.join(System.tmp_dir!(), "pkdc_csp_scan_#{System.unique_integer([:positive])}.ex")

    File.write!(path, """
    defmodule X do
      def a(assigns) do
        ~H\"\"\"
        <div>
          <script
            defer
          >
          </script>
        </div>
        \"\"\"
      end

      def b, do: "<style>.x{}</style>"
    end
    """)

    openings = tag_openings(path)
    File.rm!(path)

    assert Enum.any?(openings, fn {opening, line} -> opening =~ "<script" and line == 5 end)
    assert Enum.any?(openings, fn {opening, line} -> opening == "<style>" and line == 13 end)
  end

  test "the documents page mounts its hook, and the bundle defines it" do
    live = File.read!("lib/phoenix_kit_document_creator/web/documents_live.ex")
    assert live =~ ~s(phx-hook="PhoenixKitDocumentCreatorPage")

    [%{app: :phoenix_kit_document_creator, file: file, global: global}] =
      PhoenixKitDocumentCreator.js_sources()

    bundle = File.read!(Path.join(:code.priv_dir(:phoenix_kit_document_creator), file))
    assert bundle =~ "window.#{global} = {"
    assert bundle =~ "PhoenixKitDocumentCreatorPage: Page"
  end

  # `nonce={…}` is HEEx. In a plain string it is rendered as written.
  test "a `nonce={…}` attribute in an .ex file sits inside a ~H template" do
    offenders =
      for path <- Path.wildcard("lib/**/*.ex"),
          lines = path |> File.read!() |> code_lines(),
          {line, number} <- lines,
          line =~ "nonce={PhoenixKitDocumentCreator.Web.CSP",
          not in_heex?(lines, number),
          do: "#{path}:#{number}"

    assert offenders == [],
           "write `<style\#{PhoenixKitDocumentCreator.Web.CSP.attr(:style)}>` in a plain string:\n" <>
             Enum.join(offenders, "\n")
  end

  @events ~w(click dblclick change input submit reset invalid select focus blur focusin focusout
             keydown keyup keypress load error scroll wheel resize toggle contextmenu copy cut
             paste drop) ++
            ~w(mousedown mouseup mouseover mouseout mousemove mouseenter mouseleave) ++
            ~w(touchstart touchend touchmove pointerdown pointerup pointermove) ++
            ~w(dragstart dragend dragover dragenter dragleave animationend transitionend)
  @handler Regex.compile!("\\son[a-z]+=[\"'{]|\\son(?:#{Enum.join(@events, "|")})\\s*=\\s*[\"'{]")
  @js_url ~r/\b(?:href|src|action|formaction)\s*=\s*["'{]\s*["']?\s*javascript:/i

  test "no markup in lib/ carries an inline event handler" do
    offenders =
      for path <- Path.wildcard("lib/**/*.{ex,heex}"),
          {line, number} <- path |> File.read!() |> code_lines(),
          not (line =~ ~r/^\s*(#|iex>|\.\.\.>)/),
          line =~ @handler or line =~ @js_url,
          do: "#{path}:#{number}"

    assert offenders == [],
           "inline handlers (no nonce covers them; use a `phx-` binding, or a hook in " <>
             "phoenix_kit_document_creator.js):\n" <>
             Enum.join(offenders, "\n")
  end

  test "the handler pattern catches what it is for" do
    assert ~S|<button onclick="window.print()">| =~ @handler
    assert ~s(<img onerror={@x}>) =~ @handler
    assert ~S|<a href="javascript:void(0)">| =~ @js_url
    refute ~s(<button phx-click="go" data-x>) =~ @handler
  end

  test "the JS builds no markup with an inline event handler" do
    offenders =
      for file <- @bundles,
          {line, number} <- bundle_lines(file),
          not (line =~ ~r{^\s*(//|\*|/\*)}),
          line =~ ~r/\son[a-z]+=\\?["']/ or line =~ ~r/["'`]\s*javascript:/i,
          do: "#{file}:#{number}"

    assert offenders == [], Enum.join(offenders, "\n")
  end

  test "the JS creates no <style>/<script>, as an element or as a string" do
    offenders =
      for file <- @bundles,
          {line, number} <- bundle_lines(file),
          not (line =~ ~r{^\s*(//|\*|/\*)}),
          problem = element_problem(line),
          do: "#{file}:#{number} #{problem}"

    assert offenders == [], Enum.join(offenders, "\n")
  end

  defp element_problem(line) do
    cond do
      line =~ ~r/createElement\(["']style["']\)/ ->
        "creates a <style> (stamp it with core's `PhoenixKitInternals.adoptStyle` first)"

      line =~ ~r/createElement\(["']script["']\)/ ->
        "creates a <script>"

      line =~ ~r/["'`]<(style|script)\b/ ->
        "builds a <style>/<script> tag as a string"

      true ->
        nil
    end
  end

  describe "PhoenixKitDocumentCreator.Web.CSP" do
    # Whatever core is installed (the published one has no `PhoenixKitWeb.CSP`),
    # a page with no nonce renders as it always did.
    test "with no nonce on the page: no attribute" do
      assert CSP.nonce(:style) == nil
      assert CSP.nonce(:script) == nil
      assert CSP.attr(:style) == ""
      assert CSP.on_mount(:default, %{}, %{}, :socket) == {:cont, :socket}
    end

    test "with core's CSP support: the nonce a parent handed over is restored" do
      if Code.ensure_loaded?(PhoenixKitWeb.CSP) do
        session = %{"phoenix_kit_csp_nonces" => %{"style" => "st-1", "script" => "sc-1"}}
        assert CSP.on_mount(:default, %{}, session, :socket) == {:cont, :socket}

        assert CSP.nonce(:style) == "st-1"
        assert CSP.nonce(:script) == "sc-1"
        assert CSP.attr(:style) == ~s( nonce="st-1")
      end
    end
  end

  defp bundle_lines(file) do
    "priv/static/assets/#{file}" |> File.read!() |> String.split("\n") |> Enum.with_index(1)
  end

  defp in_heex?(lines, number) do
    lines
    |> Enum.take(number - 1)
    |> Enum.reverse()
    |> Enum.find(fn {line, _} -> line =~ ~s(""") end)
    |> case do
      {opener, _} -> opener =~ ~s(~H""")
      nil -> false
    end
  end

  defp tag_openings(path) do
    source = path |> File.read!() |> markup_source()

    for [{start, length}] <- Regex.scan(@tag_opening, source, return: :index, capture: :first) do
      line = source |> binary_part(0, start) |> String.split("\n") |> length()
      {binary_part(source, start, length), line}
    end
  end

  # The source with what is not markup blanked, line numbers kept:
  # documentation, HEEx comments and Elixir comment lines.
  defp markup_source(source) do
    blank = fn text -> String.replace(text, ~r/[^\n]/, "") end

    source
    |> then(&Regex.replace(@doc_heredoc, &1, blank))
    |> then(&Regex.replace(~r/@(?:moduledoc|doc|typedoc)\s+"[^"\n]*"/, &1, blank))
    |> then(&Regex.replace(~r/<%!--.*?--%>/s, &1, blank))
    |> then(&Regex.replace(~r/^[ \t]*#[^\n]*$/m, &1, ""))
  end

  defp code_lines(source) do
    @doc_heredoc
    |> Regex.replace(source, fn doc -> String.replace(doc, ~r/[^\n]/, "") end)
    |> String.split("\n")
    |> Enum.with_index(1)
  end
end
