require "test_helper"

class ModeratedProfilesTest < ActionDispatch::IntegrationTest
  setup do
    @tom = profiles(:two)
    @tom.update_columns(about_me: "Hello from Tom", interests: { "music" => "Loud things" })
    host! "tom.glitterbox-profiles.test"
  end

  test "hidden parts aren't shown" do
    @tom.hide!(:about_me)
    @tom.hide!(:interests)

    get "/"
    assert_select ".about .moderated", text: "Hidden by Glitterbox's moderators."
    assert_no_match "Hello from Tom", response.body
    assert_select ".interests", count: 0
  end

  test "a hidden picture isn't served" do
    @tom.avatar.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
    @tom.hide!(:avatar)

    get "/avatars/tom"
    assert_response :not_found
  end

  test "a held picture isn't served until it's approved" do
    @tom.pending_avatar.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")

    get "/avatars/tom"
    assert_response :not_found
  end

  test "a suspended profile says so, and nothing else" do
    @tom.update_column(:suspended_at, Time.current)

    get "/"
    assert_select "h1", text: "This profile is suspended"
    assert_no_match "Hello from Tom", response.body
  end

  test "the Glitterbox bar links back to the app, and to upvote or report the profile" do
    get "/"
    assert_select "nav.glitterbox-bar" do
      assert_select "a[href=?]", "http://glitterbox.test/", text: "Glitterbox"
      assert_select "a[href=?]", "http://glitterbox.test/#profiles", text: "More profiles"
      assert_select "a[href=?]", "http://glitterbox.test/profile/edit", text: "Edit your profile"
      assert_select "a[href=?][title=?]", "http://glitterbox.test/upvotes/new?username=tom", "Upvote this profile", text: "👍 Upvote"
      assert_select "a[href=?][title=?]", "http://glitterbox.test/reports/new?username=tom", "Report this profile", text: "Report"
    end
  end
end
