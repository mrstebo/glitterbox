require "test_helper"

class Profiles::AvatarsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  teardown { Moderation.classifier = nil }

  def classifier_says(score) = Moderation.classifier = Moderation::Fake.new(picture_score: score)
  test "uploading needs you to be signed in" do
    post profile_avatar_path, params: { avatar: fixture_file_upload("avatar.png", "image/png") }

    assert_redirected_to new_session_path
    assert_not profiles(:one).avatar.attached?
  end

  test "a new picture waits to be checked, then goes live" do
    sign_in_as users(:one)

    post profile_avatar_path, params: { avatar: fixture_file_upload("avatar.png", "image/png") }

    assert_redirected_to edit_profile_path
    profile = profiles(:one).reload
    assert profile.pending_avatar.attached?
    assert_not profile.avatar.attached?, "nobody else sees it yet"
    assert_enqueued_with job: PictureCheckJob

    perform_enqueued_jobs
    profile.reload
    assert profile.avatar.attached?
    assert_not profile.pending_avatar.attached?
  end

  test "a picture the classifier isn't sure about waits for a person" do
    classifier_says 0.5
    sign_in_as users(:one)

    perform_enqueued_jobs do
      post profile_avatar_path, params: { avatar: fixture_file_upload("avatar.png", "image/png") }
    end

    profile = profiles(:one).reload
    assert profile.pending_avatar.attached?
    assert_not profile.avatar.attached?
    assert_equal [ [ "avatar", "classifier", "open" ] ], profile.moderation_cases.pluck(:subject, :source, :state)
  end

  test "a picture the classifier is sure about is turned down, and can be appealed" do
    classifier_says 0.97
    sign_in_as users(:one)

    perform_enqueued_jobs do
      post profile_avatar_path, params: { avatar: fixture_file_upload("avatar.png", "image/png") }
    end

    profile = profiles(:one).reload
    assert_not profile.avatar.attached?
    assert_not profile.pending_avatar.attached?
    kase = profile.moderation_cases.sole
    assert_equal [ "closed", "hidden" ], [ kase.state, kase.outcome ]
    assert_nil kase.actions.sole.moderator, "the classifier decided"
    assert kase.appealable?
    assert kase.picture, "the picture is kept in case of an appeal"
  end

  test "a picture on the block list never shows, even smaller and re-saved" do
    BlockedPicture.create!(fingerprint: Moderation::PictureHash.fingerprint(file_fixture("cartoon-gaz.png")), note: "a stand-in for the demo")
    sign_in_as users(:one)

    Tempfile.create([ "copy", ".jpg" ]) do |copy|
      Vips::Image.new_from_file(file_fixture("cartoon-gaz.png").to_s).flatten(background: [ 255, 255, 255 ]).resize(0.5).write_to_file(copy.path, Q: 50)
      perform_enqueued_jobs { post profile_avatar_path, params: { avatar: Rack::Test::UploadedFile.new(copy.path, "image/jpeg") } }
    end

    profile = profiles(:one).reload
    assert_not profile.avatar.attached?
    assert_equal [ "block_list", "hidden" ], profile.moderation_cases.sole.then { [ it.source, it.outcome ] }
  end

  test "something that isn't a picture is turned away" do
    sign_in_as users(:one)

    post profile_avatar_path, params: { avatar: fixture_file_upload("not-a-picture.txt", "image/png") }

    assert_redirected_to edit_profile_path
    assert_not profiles(:one).reload.avatar.attached?
    assert_equal [ "needs to be a JPEG, PNG or WebP picture" ], session[:inertia_errors][:avatar]
  end

  test "removing your picture" do
    sign_in_as users(:one)
    profiles(:one).avatar.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")

    delete profile_avatar_path

    assert_redirected_to edit_profile_path
    assert_not profiles(:one).reload.avatar.attached?
  end
end
