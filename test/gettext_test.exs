defmodule PhoenixKitDocumentCreator.GettextTest do
  # `async: false` per the per-module-i18n guide § Test pattern:
  # `Gettext.put_locale/2` mutates the calling process's process dictionary,
  # and although ExUnit gives each test its own process so `async: true`
  # is in practice safe, the guide pins this to `false` for clarity.
  use ExUnit.Case, async: false

  alias PhoenixKit.Dashboard.Tab

  test "PhoenixKitDocumentCreator.Gettext compiles and is a valid gettext backend" do
    assert Code.ensure_loaded?(PhoenixKitDocumentCreator.Gettext)
  end

  test "Tab.localized_label/1 returns Russian translation for Document Creator" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "ru")

    tab = %Tab{
      id: :admin_document_creator,
      label: "Document Creator",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    assert Tab.localized_label(tab) == "Создание документов"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "Tab.localized_label/1 returns Estonian translation for Document Creator" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "et")

    tab = %Tab{
      id: :admin_document_creator,
      label: "Document Creator",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    assert Tab.localized_label(tab) == "Dokumentide loomine"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "Tab.localized_label/1 translates child tab labels (Documents/Templates) in ru" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "ru")

    docs = %Tab{
      id: :admin_document_creator_documents,
      label: "Documents",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    templates = %Tab{
      id: :admin_document_creator_templates,
      label: "Templates",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    assert Tab.localized_label(docs) == "Документы"
    assert Tab.localized_label(templates) == "Шаблоны"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "Tab.localized_label/1 translates child tab labels (Documents/Templates) in et" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "et")

    docs = %Tab{
      id: :admin_document_creator_documents,
      label: "Documents",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    templates = %Tab{
      id: :admin_document_creator_templates,
      label: "Templates",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    assert Tab.localized_label(docs) == "Dokumendid"
    assert Tab.localized_label(templates) == "Mallid"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "Tab.localized_label/1 falls back to raw label when no gettext_backend set" do
    tab = %Tab{id: :admin_document_creator, label: "Document Creator"}
    assert Tab.localized_label(tab) == "Document Creator"
  end

  test "Tab.localized_label/1 falls back to msgid when translation is missing" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "ru")

    tab = %Tab{
      id: :admin_unknown,
      label: "This string has no translation",
      gettext_backend: PhoenixKitDocumentCreator.Gettext,
      gettext_domain: "default"
    }

    assert Tab.localized_label(tab) == "This string has no translation"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  # Real `admin_tabs/0` / `settings_tabs/0` output — catches config drift
  # if a Tab label is renamed in the module but the corresponding msgid
  # isn't updated in the .po files. The hand-constructed tests above
  # cover the helper's branching; these cover the wiring.
  test "real admin_tabs/0 labels translate via the configured backend (ru)" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "ru")

    labels = Map.new(PhoenixKitDocumentCreator.admin_tabs(), &{&1.id, Tab.localized_label(&1)})

    assert labels[:admin_document_creator] == "Создание документов"
    assert labels[:admin_document_creator_documents] == "Документы"
    assert labels[:admin_document_creator_templates] == "Шаблоны"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "real admin_tabs/0 labels translate via the configured backend (et)" do
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "et")

    labels = Map.new(PhoenixKitDocumentCreator.admin_tabs(), &{&1.id, Tab.localized_label(&1)})

    assert labels[:admin_document_creator] == "Dokumentide loomine"
    assert labels[:admin_document_creator_documents] == "Dokumendid"
    assert labels[:admin_document_creator_templates] == "Mallid"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "real settings_tabs/0 label translates via the configured backend (ru/et)" do
    [settings_tab] = PhoenixKitDocumentCreator.settings_tabs()

    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "ru")
    assert Tab.localized_label(settings_tab) == "Создание документов"

    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "et")
    assert Tab.localized_label(settings_tab) == "Dokumentide loomine"
  after
    Gettext.put_locale(PhoenixKitDocumentCreator.Gettext, "en")
  end

  test "every admin/settings tab carries the module's gettext_backend" do
    tabs = PhoenixKitDocumentCreator.admin_tabs() ++ PhoenixKitDocumentCreator.settings_tabs()

    for tab <- tabs do
      assert tab.gettext_backend == PhoenixKitDocumentCreator.Gettext,
             "Tab #{inspect(tab.id)} is missing gettext_backend wiring — " <>
               "labels won't translate at render time"
    end
  end

  # Image picker catalogue (lib/.../web/components/image_picker.ex).
  #
  # `Gettext.dngettext/6` (and `dgettext/4`) read the *process* locale —
  # they take no locale argument — so each lookup below runs inside
  # `Gettext.with_locale/3`, which sets the locale for the duration of the
  # given function and restores it afterwards. Iterating a list of locale
  # strings without that wrapper would silently assert against whatever
  # locale the process already had set.

  test "image picker plural counter resolves correctly in ru for 1, 2, 5, 11, 21" do
    Gettext.with_locale(PhoenixKitDocumentCreator.Gettext, "ru", fn ->
      for {count, expected} <- [
            {1, "1 файл"},
            {2, "2 файла"},
            {5, "5 файлов"},
            {11, "11 файлов"},
            {21, "21 файл"}
          ] do
        assert Gettext.dngettext(
                 PhoenixKitDocumentCreator.Gettext,
                 "default",
                 "%{count} file",
                 "%{count} files",
                 count,
                 %{count: count}
               ) == expected
      end
    end)
  end

  test "image picker plural counter resolves correctly in et for 1 and 2" do
    Gettext.with_locale(PhoenixKitDocumentCreator.Gettext, "et", fn ->
      for {count, expected} <- [{1, "1 fail"}, {2, "2 faili"}] do
        assert Gettext.dngettext(
                 PhoenixKitDocumentCreator.Gettext,
                 "default",
                 "%{count} file",
                 "%{count} files",
                 count,
                 %{count: count}
               ) == expected
      end
    end)
  end

  test "image picker singular msgids resolve in et" do
    Gettext.with_locale(PhoenixKitDocumentCreator.Gettext, "et", fn ->
      for {msgid, expected} <- [
            {"Previous", "Eelmine"},
            {"Next", "Järgmine"},
            {"Remove", "Eemalda"},
            {"Reset", "Lähtesta"},
            {"No files found", "Faile ei leitud"},
            {"Search by name…", "Otsi nime järgi…"}
          ] do
        assert Gettext.dgettext(PhoenixKitDocumentCreator.Gettext, "default", msgid) == expected
      end
    end)
  end

  test "image picker singular msgids resolve in ru" do
    Gettext.with_locale(PhoenixKitDocumentCreator.Gettext, "ru", fn ->
      for {msgid, expected} <- [
            {"Previous", "Назад"},
            {"Next", "Вперёд"},
            {"Remove", "Убрать"},
            {"Reset", "Сбросить"},
            {"No files found", "Файлы не найдены"},
            {"Search by name…", "Поиск по имени…"}
          ] do
        assert Gettext.dgettext(PhoenixKitDocumentCreator.Gettext, "default", msgid) == expected
      end
    end)
  end
end
