# frozen_string_literal: true

module RedmineBranding
  # Startseite für angemeldete Benutzer (Administration → Branding):
  #
  #   home      Redmines Hauptseite (Willkommenstext und News), wie im Kern
  #   my_page   die nackte Adresse leitet auf "Meine Seite" weiter; der
  #             Menüpunkt "Hauptseite" entfällt, er täte dasselbe wie
  #             "Meine Seite"
  #
  # Nicht angemeldete Besucher sehen immer die Hauptseite bzw. die Anmeldung.
  module StartPage
    CHOICES = %w[home my_page].freeze
    DEFAULT = 'home'

    module_function

    def choice
      value = Settings.read['start_page'].to_s
      CHOICES.include?(value) ? value : DEFAULT
    end

    def my_page_for?(user)
      choice == 'my_page' && user&.logged?
    end

    def label_for(value)
      I18n.t(value == 'my_page' ? :label_my_page : :label_home)
    end

    # Menüpunkt "Hauptseite" oben: derselbe wie im Kern, aber ausgeblendet,
    # solange die Startseite auf "Meine Seite" weiterleitet. Redmines Menüs
    # kennen die Bedingung nur beim Anlegen, deshalb wird der Eintrag ersetzt.
    def install_menu
      Redmine::MenuManager.map(:top_menu) do |menu|
        menu.delete(:home)
        menu.push :home, :home_path, first: true, if: proc { !RedmineBranding::StartPage.my_page_for?(User.current) }
      end
    end

    # WelcomeController: angemeldete Benutzer von der Hauptseite weiterleiten
    module WelcomeControllerPatch
      extend ActiveSupport::Concern

      included do
        before_action :branding_redirect_to_start_page, only: :index
      end

      private

      def branding_redirect_to_start_page
        redirect_to my_page_path if RedmineBranding::StartPage.my_page_for?(User.current)
      end
    end
  end
end
