# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

# Menüpunkte ausblenden: Menü oben, Hauptmenü, Projektmenü
class MenuItemsTest < Redmine::IntegrationTest
  include RedmineBranding::TestHelper

  fixtures :users, :email_addresses, :user_preferences, :roles, :members, :member_roles,
           :projects, :enabled_modules, :trackers, :projects_trackers, :issue_statuses, :issues, :enumerations

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_ohne_einstellung_bleiben_alle_menuepunkte
    log_user('admin', 'admin')
    get '/projects'
    assert_select '#main-menu a.activity'
    assert_select '#top-menu a.help'
  end

  def test_ausgeblendete_punkte_fehlen_auch_fuer_admins
    RedmineBranding::Settings.write('hidden_menu_items' => { 'application_menu' => %w[activity gantt], 'top_menu' => %w[help],
                                                             'project_menu' => %w[activity] })
    log_user('admin', 'admin')
    get '/projects'
    assert_select '#main-menu a.activity', 0
    assert_select '#main-menu a.gantt', 0
    assert_select '#main-menu a.issues'
    assert_select '#top-menu a.help', 0
    assert_select '#top-menu a.administration'

    get '/projects/ecookbook'
    assert_select '#main-menu a.activity', 0
    assert_select '#main-menu a.overview'

    # nur der Menüpunkt fehlt, die Seite bleibt erreichbar
    get '/activity'
    assert_response :success
  end

  # Derselbe Name in einem anderen Menü bleibt stehen
  def test_ausblenden_gilt_je_menue
    RedmineBranding::Settings.write('hidden_menu_items' => { 'application_menu' => %w[activity] })
    log_user('admin', 'admin')
    get '/projects/ecookbook'
    assert_select '#main-menu a.activity'
  end

  def test_admin_waehlt_menuepunkte_aus
    log_user('admin', 'admin')
    get '/admin/branding'
    assert_select 'input#branding_hide_application_menu_activity:not([checked])'
    assert_select 'input#branding_hide_top_menu_administration', 0, 'Administration lässt sich nicht ausblenden'

    post '/admin/branding/options', params: { logo_link: 'my_page', login_logo: '1', menu_items: '1',
                                              hidden_menu_items: { application_menu: %w[activity news gibtsnicht], top_menu: %w[administration help] } }
    assert_redirected_to '/admin/branding'
    assert_equal({ 'application_menu' => %w[activity news], 'top_menu' => %w[help] }, RedmineBranding::MenuItems.hidden)
    get '/admin/branding'
    assert_select 'input#branding_hide_application_menu_activity[checked]'

    # ohne das Kennzeichen des Formulars bleibt die Auswahl stehen, mit ihm und ohne Haken wird sie leer
    post '/admin/branding/options', params: { logo_link: 'my_page', login_logo: '1' }
    assert_equal %w[activity news], RedmineBranding::MenuItems.hidden['application_menu']
    post '/admin/branding/options', params: { logo_link: 'my_page', login_logo: '1', menu_items: '1' }
    assert_empty RedmineBranding::MenuItems.hidden
  end
end
