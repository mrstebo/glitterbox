require "test_helper"

class AppealsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stebo = profiles(:one)
    @stebo.update_columns(about_me: "ur an idiot lol")
    @kase = @stebo.moderation_cases.create!(subject: "about_me", source: "classifier", snapshot: "ur an idiot lol")
    @kase.decide!("hide_about_me", moderator: nil, reason: TextCheckJob::LOOKS_ABUSIVE)
    sign_in_as users(:one)
  end

  test "appealing sends it back to a person, once" do
    post appeals_path, params: { case_id: @kase.id, note: "It's a joke between friends!" }
    post appeals_path, params: { case_id: @kase.id, note: "Again!" }

    assert @kase.reload.waiting?
    assert_equal "It's a joke between friends!", @kase.appeal.note
    assert_equal 1, Appeal.count
  end

  test "you can only appeal decisions about your own profile" do
    tom_case = profiles(:two).moderation_cases.create!(subject: "about_me", source: "classifier")
    tom_case.decide!("hide_about_me", moderator: nil, reason: "x")

    post appeals_path, params: { case_id: tom_case.id }
    assert_response :not_found
  end

  test "a moderator overturning it puts it back, and says so" do
    post appeals_path, params: { case_id: @kase.id }
    @kase.reload.decide!("approve", moderator: users(:daisy), reason: "It's fine in context")

    assert_not @stebo.reload.hidden?(:about_me)
    assert_equal "overturned", @kase.appeal.reload.outcome

    get edit_profile_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version.to_s }
    notice = response.parsed_body.dig("props", "moderation", "notices").sole
    assert_equal [ "Your About me", "overturned", false ], notice.values_at("what", "appeal", "appealable")
  end
end
