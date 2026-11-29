require "application_system_test_case"

class DisplayNamesTest < ApplicationSystemTestCase
  setup do
    sign_in_through_the_browser(users(:one))
    visit_the_editor
  end

  test "the buttons wrap what you've selected in a code" do
    # CI's Chrome sometimes drops a click, so try again, starting from scratch
    # each time so a late click can't wrap the name twice.
    3.times do
      fill_in "Display name", with: "StEbO"
      execute_script("const field = document.querySelector('.display-name-field input'); field.focus(); field.setSelectionRange(0, 5)")
      click_button "red"
      break if page.has_field?("Display name", with: "[c=4]StEbO[/c]", wait: 1)
    end

    assert_field "Display name", with: "[c=4]StEbO[/c]"
    within_preview { assert_selector "h1 .dn-c4", text: "StEbO" }
  end

  test "a Messenger Plus! name, in colour and moving, on your profile" do
    fill_in "Display name", with: "[glow][wave=5][c=4]StEbO[/c=12][/wave][/glow]"
    within_preview { assert_selector "h1 .dn-wave .dn-ch", count: 5 }
    click_button "Save"
    assert_text "Profile saved."

    visit profile_page_url("stebo")
    assert_selector "h1 .dn-glow .dn-wave.dn-delay-5 .dn-split .dn-ch", count: 5
    # Screen readers get the name in one piece, not five letters.
    assert_selector "h1 .dn-sr", text: "StEbO", visible: :all
    assert_equal "StEbO on Glitterbox", title

    first, last = evaluate_script(<<~JS)
      [...document.querySelectorAll("h1 .dn-ch")].map((letter) => getComputedStyle(letter).color).filter((_, i, all) => i === 0 || i === all.length - 1)
    JS
    assert_not_equal first, last, "the letters should run from one colour to the other"
    assert_equal 0, evaluate_script("document.querySelectorAll('main.profile [style]').length"), "no inline styles"
  end

  test "a name that looks like Daisy won't save" do
    fill_in "Display name", with: "Dаisy" # a Cyrillic а
    click_button "Save"

    assert_text "look like Daisy or the Glitterbox team"
    assert_equal "StEbO", profiles(:one).reload.display_name, "nothing was saved"
  end
end
