require "application_system_test_case"

class ProfilesTest < ApplicationSystemTestCase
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
    within(".preview") { assert_text "~*~GlItTeRfAn~*~" }
    click_button "Save"

    assert_text "Profile saved."

    visit public_profile_path("glitterfan")
    assert_selector "h1", text: "~*~GlItTeRfAn~*~"
    assert_text "Top 8 or nothing."
  end

  test "theming your profile" do
    visit new_session_path
    fill_in "Email address", with: users(:one).email_address
    fill_in "Password", with: "password"
    click_button "Sign in"
    assert_button "Sign out"
    visit edit_profile_path

    find("label.pattern", text: "Glitter").click
    select "Typewriter", from: "Font"
    within(".preview") { assert_selector ".glitterbox-profile[data-pattern=glitter][data-font=typewriter]" }
    click_button "Save"
    assert_text "Profile saved."

    visit public_profile_path("stebo")
    assert_selector "body[data-pattern=glitter][data-font=typewriter]"
  end
end
