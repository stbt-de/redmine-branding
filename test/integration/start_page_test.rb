# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

# Startseite für angemeldete Benutzer: Hauptseite (wie im Kern) oder Meine Seite
class StartPageTest < Redmine::IntegrationTest
  include RedmineBranding::TestHelper

  fixtures :users, :email_addresses, :user_preferences, :roles, :members, :member_roles,
           :projects, :enabled_modules

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_ohne_einstellung_bleibt_die_hauptseite
    log_user('jsmith', 'jsmith')
    get '/'
    assert_response :success
    assert_select '#top-menu a.home'
  end

  def test_meine_seite_leitet_angemeldete_weiter_und_blendet_hauptseite_aus
    RedmineBranding::Settings.write('start_page' => 'my_page')
    log_user('jsmith', 'jsmith')
    get '/'
    assert_redirected_to '/my/page'
    follow_redirect!
    assert_response :success
    assert_select '#top-menu a.home', 0
    assert_select '#top-menu a.my-page'
  end

  def test_besucher_ohne_anmeldung_sehen_die_hauptseite
    RedmineBranding::Settings.write('start_page' => 'my_page')
    with_settings login_required: '0' do
      get '/'
      assert_response :success
      assert_select '#top-menu a.home'
    end
  end

  def test_admin_stellt_die_startseite_um
    log_user('admin', 'admin')
    get '/admin/branding'
    assert_select 'select#branding_start_page option[selected][value=home]'

    post '/admin/branding/options', params: { logo_link: 'my_page', login_logo: '1', start_page: 'my_page' }
    assert_redirected_to '/admin/branding'
    assert_equal 'my_page', RedmineBranding::StartPage.choice

    # ohne den Wert (oder mit einem unbekannten) bleibt die Einstellung stehen
    post '/admin/branding/options', params: { logo_link: 'my_page', login_logo: '1', start_page: 'irgendwas' }
    assert_equal 'my_page', RedmineBranding::StartPage.choice
    post '/admin/branding/options', params: { logo_link: 'my_page', login_logo: '1' }
    assert_equal 'my_page', RedmineBranding::StartPage.choice
  end
end
