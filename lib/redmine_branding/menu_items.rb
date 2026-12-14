# frozen_string_literal: true

module RedmineBranding
  # Menüpunkte ausblenden (Administration → Branding): je Menü eine Liste von
  # Namen, die niemandem mehr angezeigt werden – auch Admins nicht.
  #
  #   'hidden_menu_items' => { 'application_menu' => %w[activity gantt calendar news],
  #                            'project_menu' => %w[activity], 'top_menu' => %w[help] }
  #
  # Ausgeblendet wird nur der Menüpunkt; die Seite dahinter bleibt über ihre
  # Adresse erreichbar und Redmines Rechte gelten unverändert. Wer ein Modul
  # (Gantt, Kalender, News) ganz loswerden will, schaltet es in den Projekten ab.
  module MenuItems
    # Menüs mit Überschrift auf der Einstellungsseite
    MENUS = { 'top_menu' => :label_branding_menu_top, 'application_menu' => :label_branding_menu_application,
              'project_menu' => :label_branding_menu_project }.freeze
    # Bleibt immer sichtbar: ohne diesen Punkt fände ein Admin die Einstellung nicht wieder
    PROTECTED = { 'top_menu' => %w[administration] }.freeze

    module_function

    # { 'application_menu' => ['activity', …] }, nur bekannte Menüs
    def hidden
      value = Settings.read['hidden_menu_items']
      return {} unless value.is_a?(Hash)

      value.to_h.stringify_keys.slice(*MENUS.keys).transform_values { |names| Array(names).map(&:to_s).reject(&:blank?) }
           .reject { |_, names| names.empty? }
    end

    # Eingabe des Formulars bereinigen: nur Menüpunkte, die es gibt und die sich ausblenden lassen
    def sanitize(input)
      input = input.respond_to?(:to_unsafe_h) ? input.to_unsafe_h : input.to_h
      MENUS.keys.to_h do |menu|
        allowed = items(menu).map { |item| item.name.to_s }
        [menu, Array(input[menu] || input[menu.to_sym]).map(&:to_s) & allowed]
      end.reject { |_, names| names.empty? }
    end

    # Menüpunkte der obersten Ebene, die sich ausblenden lassen
    def items(menu)
      Redmine::MenuManager.items(menu.to_sym).root.children.reject { |item| PROTECTED.fetch(menu.to_s, []).include?(item.name.to_s) }
    end

    # Beschriftung wie im Menü; manche Punkte berechnen sie aus dem Projekt
    def caption(item)
      item.caption(nil).presence || item.name.to_s.humanize
    rescue StandardError
      item.name.to_s.humanize
    end

    def hidden?(item)
      hidden.any? do |menu, names|
        names.include?(item.name.to_s) && items(menu).any? { |candidate| candidate.equal?(item) }
      end
    end

    # Redmine fragt jeden Menüpunkt vor der Ausgabe, ob er erlaubt ist
    module MenuItemPatch
      def allowed?(user, project)
        return false if RedmineBranding::MenuItems.hidden?(self)

        super
      end
    end
  end
end
