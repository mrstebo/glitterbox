require "test_helper"

class DisplayNamesHelperTest < ActionView::TestCase
  def profile_named(name) = Profile.new(username: "someone", display_name: name)

  test "draws the name as spans with classes, and escapes the text" do
    html = display_name_tag(profile_named("[c=4]<b>hi</b>[/c]"))

    assert_dom_equal %(<span class="display-name"><span class="dn-c dn-c4">&lt;b&gt;hi&lt;/b&gt;</span></span>), html
    assert_no_match(/style=/, html)
  end

  test "names split into letters are read out whole" do
    html = display_name_tag(profile_named("[wave]Hi[/wave]"))

    assert_match %(<span aria-hidden="true">), html
    assert_match %(<span class="dn-sr">Hi</span>), html
  end
end
