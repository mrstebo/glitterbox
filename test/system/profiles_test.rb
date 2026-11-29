require "application_system_test_case"

class ProfilesTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper

  test "signing up, editing your profile and viewing it" do
    visit new_registration_path

    fill_in "Username", with: "glitterfan"
    fill_in "Email address", with: "fan@example.com"
    fill_in "Password", with: "glitter123"
    click_button "Sign up"

    assert_text "Welcome to Glitterbox!"
    assert_selector "h1", text: "Edit your profile"

    fill_in "Display name", with: "~*~GlItTeRfAn~*~"
    fill_in "About me", with: "Top 8 or nothing."
    within_preview { assert_text "~*~GlItTeRfAn~*~" }
    click_button "Save"

    assert_text "Profile saved."

    visit profile_page_url("glitterfan")
    assert_selector "h1", text: "~*~GlItTeRfAn~*~"
    assert_text "Top 8 or nothing."
  end

  test "adding a profile picture" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor

    attach_file "Add a picture", file_fixture("avatar.png").to_s, make_visible: true

    # New pictures are checked before they go up (see ModerationTest).
    assert_text "Checking your new picture"
    perform_enqueued_jobs
    assert_selector "img[alt='Your profile picture']", wait: 10
    within_preview { assert_selector "main.profile header img.avatar" }

    visit profile_page_url("stebo")
    assert_selector "main.profile header img.avatar"
    assert_equal 400, evaluate_script("document.querySelector('main.profile header img.avatar').naturalWidth")
  end

  test "theming your profile" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor

    find("label.pattern", text: "Glitter").click
    select "Typewriter", from: "Font"
    within_preview { assert_selector "body[data-pattern=glitter][data-font=typewriter]" }
    click_button "Save"
    assert_text "Profile saved."

    visit profile_page_url("stebo")
    assert_selector "body[data-pattern=glitter][data-font=typewriter]"
  end

  test "the editor never scrolls sideways" do
    # Hidden radio buttons once picked up the form's "width: 100%", and being
    # absolutely positioned, that meant the width of the whole window.
    sign_in_through_the_browser(users(:one))
    visit_the_editor

    assert_equal evaluate_script("document.documentElement.clientWidth"),
      evaluate_script("document.documentElement.scrollWidth")
  end
end
