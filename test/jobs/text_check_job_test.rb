require "test_helper"

class TextCheckJobTest < ActiveJob::TestCase
  setup { @stebo = profiles(:one) }

  test "saving what you've written checks it in the background" do
    assert_enqueued_with(job: TextCheckJob, args: [ @stebo.id ]) { @stebo.update!(about_me: "Hello!") }
    assert_no_enqueued_jobs(only: TextCheckJob) { @stebo.update!(mood: "happy") }
  end

  test "words that are clearly nasty are hidden straight away, and can be appealed" do
    @stebo.update!(about_me: "ur an idiot lol")
    perform_enqueued_jobs

    assert @stebo.reload.hidden?(:about_me)
    kase = @stebo.moderation_cases.sole
    assert_equal [ "about_me", "hidden", "ur an idiot lol" ], [ kase.subject, kase.outcome, kase.snapshot ]
    assert kase.appealable?
  end

  test "words it isn't sure about stay up, and wait for a person" do
    @stebo.update!(about_me: "this band is sick!!")
    perform_enqueued_jobs

    assert_not @stebo.reload.hidden?(:about_me)
    assert_equal [ [ "about_me", "open" ] ], @stebo.moderation_cases.pluck(:subject, :state)
  end

  test "the same words aren't checked twice" do
    @stebo.update!(about_me: "this band is sick!!")
    perform_enqueued_jobs
    TextCheckJob.perform_now(@stebo.id)

    assert_equal 1, @stebo.moderation_cases.count
  end

  test "fixing words the machine hid shows them again" do
    @stebo.update!(about_me: "ur an idiot lol")
    perform_enqueued_jobs
    @stebo.update!(about_me: "sorry, I was having a bad day")
    perform_enqueued_jobs

    assert_not @stebo.reload.hidden?(:about_me)
  end

  test "display names are checked as people see them, without the codes" do
    @stebo.update!(display_name: "[c=4]idiot[/c]")
    perform_enqueued_jobs

    assert @stebo.reload.hidden?(:display_name)
    assert_equal "stebo", @stebo.display_name_text, "a hidden name shows as the username"
  end
end
