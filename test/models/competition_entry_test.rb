require "test_helper"

class CompetitionEntryTest < ActiveSupport::TestCase
  setup do
    @competition = make_competition(:entries)
    @kit = competitor("kit")
    @kit.update!(about_me: "Spooky!!", theme: { accent: "#ff7a00" })
    TextCheckJob.perform_now(@kit.id)
  end

  test "entering takes a snapshot that doesn't change when the profile does" do
    entry = CompetitionEntry.enter!(@competition, @kit)
    @kit.update!(about_me: "Changed my mind", theme: { accent: "#00ff00" })

    snap = entry.reload.as_profile
    assert_equal "Spooky!!", snap.about_me
    assert_equal "#ff7a00", snap.theme.accent
    assert snap.readonly?
  end

  test "the picture is copied, so changing the real one doesn't change the entry" do
    @kit.avatar.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
    entry = CompetitionEntry.enter!(@competition, @kit)
    @kit.avatar.purge

    assert entry.reload.picture.attached?
    assert_equal "image/webp", entry.picture.content_type
    assert_match %r{\A/entries/spooky-season/picture\?v=\d+\z}, entry.picture_path
  end

  test "you can enter again to take a new snapshot, but only once each" do
    CompetitionEntry.enter!(@competition, @kit)
    @kit.update!(about_me: "Even spookier")
    TextCheckJob.perform_now(@kit.id)
    CompetitionEntry.enter!(@competition, @kit)

    assert_equal [ "Even spookier" ], @competition.entries.map { it.snapshot["about_me"] }
  end

  test "only while entries are open" do
    @competition.update!(entries_open_at: 3.days.ago, voting_opens_at: 1.day.ago, voting_closes_at: 1.day.from_now)

    error = assert_raises(CompetitionEntry::CantEnter) { CompetitionEntry.enter!(@competition, @kit) }
    assert_match "aren't open", error.message
  end

  test "only in good standing" do
    @kit.hide!(:about_me)

    assert_raises(CompetitionEntry::CantEnter) { CompetitionEntry.enter!(@competition, @kit) }
  end

  test "and only once what you've written has been checked" do
    @kit.update!(about_me: "Something new, not checked yet")

    error = assert_raises(CompetitionEntry::CantEnter) { CompetitionEntry.enter!(@competition, @kit) }
    assert_match "still being checked", error.message
  end
end
