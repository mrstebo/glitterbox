require "test_helper"

class Moderation::CasesControllerTest < ActionDispatch::IntegrationTest
  include InertiaTestHelper

  setup do
    @tom = profiles(:two)
    @moderator = users(:daisy).tap { it.update!(moderator: true) }
    @tom.update_columns(about_me: "ur an idiot lol")
    @kase = @tom.moderation_cases.create!(subject: "profile", source: "report")
    @kase.reports.create!(reporter: profiles(:one), reason: "bullying")
  end

  test "the queue doesn't exist for people who aren't moderators" do
    sign_in_as users(:one)

    get moderation_root_path
    assert_response :not_found

    post decision_moderation_case_path(@kase), params: { decision: "suspend", reason: "no" }
    assert_response :not_found
    assert_not @tom.reload.suspended?
  end

  test "moderators see what's waiting, with the reports" do
    sign_in_as @moderator

    get moderation_root_path, headers: inertia_partial("moderation/index", "cases")

    kase = response.parsed_body.dig("props", "cases").sole
    assert_equal [ "profile", "tom" ], [ kase["subject"], kase.dig("profile", "username") ]
    assert_equal "ur an idiot lol", kase["text"]
    assert_equal [ "Bullying or harassment" ], kase["reports"].map { it["reason"] }
  end

  test "hiding something needs a reason, which the owner is told" do
    sign_in_as @moderator

    post decision_moderation_case_path(@kase), params: { decision: "hide_about_me", reason: "" }
    assert_not @tom.reload.hidden?(:about_me)

    post decision_moderation_case_path(@kase), params: { decision: "hide_about_me", reason: "Calling people names isn't allowed." }
    assert @tom.reload.hidden?(:about_me)
    assert_equal [ "closed", "hidden", "Calling people names isn't allowed." ], @kase.reload.then { [ it.state, it.outcome, it.reason ] }
  end

  test "every decision is logged, and the log can't be changed" do
    sign_in_as @moderator
    post decision_moderation_case_path(@kase), params: { decision: "suspend", reason: "Repeated bullying" }

    action = @kase.actions.sole
    assert_equal [ "suspend", @moderator, "Repeated bullying" ], [ action.action, action.moderator, action.reason ]
    assert_raises(ActiveRecord::ReadOnlyRecord) { action.update!(reason: "nothing to see here") }
  end
end
