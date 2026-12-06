require "application_system_test_case"

class CompetitionsTest < ApplicationSystemTestCase
  setup do
    @stebo = profiles(:one)
    @competition = make_competition(:entries)
  end

  test "dressing up in the competition's colours and pattern, and entering" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor
    find("button.palette", match: :first).click
    assert find("input[name=pattern][value=cobwebs]", visible: :all).checked?
    click_button "Save"
    assert_text "Profile saved."
    assert_equal "cobwebs", @stebo.reload.theme.pattern
    # The text check runs in the background; here, run it now.
    TextCheckJob.perform_now(@stebo.id)

    visit competition_path(@competition)
    click_button "Enter my profile"

    assert_text "You're in!"
    assert_equal "cobwebs", @competition.entries.sole.snapshot.dig("theme", "pattern")
  end

  test "picking a favourite from the competition page" do
    tom = profiles(:two)
    TextCheckJob.perform_now(tom.id)
    CompetitionEntry.enter!(@competition, tom)
    @competition.update!(entries_open_at: 2.days.ago, voting_opens_at: 1.day.ago)
    users(:one).update_columns(created_at: 1.year.ago)

    sign_in_through_the_browser(users(:one))
    visit competition_path(@competition)
    click_link "🗳️ Vote"
    assert_text "Pick @tom's entry?"
    click_button "🗳️ Pick this entry"

    assert_text "Your pick is @tom's entry."
    assert_text "✅ your pick"
    assert_equal [ tom ], @competition.votes.map { it.entry.profile }
  end

  test "founders can wear the Founder pattern, and nobody else can" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor
    assert_no_selector "input[name=pattern][value=founder]", visible: :all

    launch = make_competition(:entries, theme: "launch", title: "Grand Opening")
    TextCheckJob.perform_now(@stebo.id)
    CompetitionEntry.enter!(launch, @stebo)
    visit_the_editor
    find("label.pattern", text: "Founder gold").click
    click_button "Save"

    assert_text "Profile saved."
    assert_equal "founder", @stebo.reload.theme.pattern
  end
end
