require "test_helper"

class Moderation::AnnouncementsControllerTest < ActionDispatch::IntegrationTest
  test "only moderators can write announcements" do
    sign_in_as users(:one)

    get moderation_announcements_path
    assert_response :not_found
    post moderation_announcements_path, params: { title: "Hacked", starts_at: Time.current }
    assert_equal 0, Announcement.count
  end

  test "a moderator writes one, and it's on the home page" do
    users(:daisy).update!(moderator: true)
    sign_in_as users(:daisy)

    post moderation_announcements_path, params: { title: "Grand Opening!", body: "Doors open 1 March.", starts_at: 1.hour.ago.strftime("%Y-%m-%dT%H:%M") }
    assert_redirected_to moderation_announcements_path

    get root_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version.to_s }
    assert_equal [ "Grand Opening!" ], response.parsed_body.dig("props", "announcements").map { it["title"] }
  end
end
