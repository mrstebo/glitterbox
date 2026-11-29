require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @tom = profiles(:two)
    sign_in_as users(:one)
  end

  test "the report page needs you to be signed in" do
    sign_out
    get new_report_path(username: "tom")
    assert_redirected_to new_session_path
  end

  test "reporting a profile opens a case for the moderators" do
    assert_difference "Report.count" do
      post reports_path, params: { username: "tom", reason: "bullying", note: "They keep posting mean things" }
    end

    kase = @tom.moderation_cases.sole
    assert_equal [ "profile", "report", "open" ], [ kase.subject, kase.source, kase.state ]
    assert_equal [ [ "bullying", "They keep posting mean things" ] ], kase.reports.pluck(:reason, :note)
  end

  test "more reports about the same profile go on the same case, once each" do
    post reports_path, params: { username: "tom", reason: "spam" }
    post reports_path, params: { username: "tom", reason: "spam" }
    sign_in_as users(:daisy)
    post reports_path, params: { username: "tom", reason: "other" }

    assert_equal 2, @tom.moderation_cases.sole.reports.count
  end

  test "a report needs a reason, and can't be about yourself" do
    post reports_path, params: { username: "tom", reason: "" }
    post reports_path, params: { username: "stebo", reason: "spam" }

    assert_equal 0, Report.count
  end

  test "a report without a CSRF token is refused" do
    with_forgery_protection do
      assert_no_difference "Report.count" do
        post reports_path, params: { username: "tom", reason: "spam" }
      end
    end
  end
end
