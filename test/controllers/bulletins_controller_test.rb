require "test_helper"

class BulletinsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stebo, @tom = profiles(:one), profiles(:two)
    Friendship.create_between!(@stebo, @tom)
    sign_in_as users(:one)
  end

  test "posting a bulletin" do
    post bulletins_path, params: { body: "Gig on Friday!" }

    assert_redirected_to root_path
    assert_equal "checking", @stebo.bulletins.sole.state
  end

  test "you can only delete your own" do
    toms = @tom.bulletins.create!(body: "Mine", state: "shown")

    delete bulletin_path(toms)
    assert_response :not_found

    mine = @stebo.bulletins.create!(body: "Oops")
    delete bulletin_path(mine)
    assert_not Bulletin.exists?(mine.id)
  end

  test "reporting a friend's bulletin opens a case, once" do
    bulletin = @tom.bulletins.create!(body: "Something mean", state: "shown")

    2.times { post report_bulletin_path(bulletin), params: { reason: "bullying" } }

    kase = bulletin.moderation_cases.sole
    assert_equal [ "report", "bulletin" ], [ kase.source, kase.subject ]
    assert_equal 1, kase.reports.count
  end

  test "you can't report one you can't see" do
    bulletin = profiles(:daisy).bulletins.create!(body: "Not for you", state: "shown")

    post report_bulletin_path(bulletin), params: { reason: "bullying" }

    assert_response :not_found
    assert_empty bulletin.moderation_cases
  end

  test "a moderator can hide a reported bulletin" do
    bulletin = @tom.bulletins.create!(body: "Something mean", state: "shown")
    post report_bulletin_path(bulletin), params: { reason: "bullying" }
    users(:daisy).update!(moderator: true)
    sign_in_as users(:daisy)

    post decision_moderation_case_path(bulletin.moderation_cases.sole), params: { decision: "hide_bulletin", reason: "Not kind." }

    assert_equal "hidden", bulletin.reload.state
  end
end
