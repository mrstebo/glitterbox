require "test_helper"

class DisplayNameTest < ActiveSupport::TestCase
  def classes_of(raw) = DisplayName.new(raw).spans.map(&:as_json)

  test "plain text is just text" do
    name = DisplayName.new("~*~xXx StEbO xXx~*~")

    assert_equal "~*~xXx StEbO xXx~*~", name.plain
    assert_equal [ { classes: [], text: "~*~xXx StEbO xXx~*~" } ], classes_of(name.raw)
  end

  test "codes become classes, and the text inside them stays text" do
    assert_equal [
      { classes: [ "dn-c", "dn-c4" ], children: [ { classes: [], text: "St" } ] },
      { classes: [ "dn-b" ], children: [ { classes: [], text: "eb" } ] },
      { classes: [], text: "o" }
    ], classes_of("[c=4]St[/c][b]eb[/b]o")
  end

  test "codes nest" do
    spans = classes_of("[b][i][u]hi[/u][/i][/b]")

    assert_equal [ "dn-b" ], spans[0][:classes]
    assert_equal [ "dn-i" ], spans[0][:children][0][:classes]
    assert_equal [ "dn-u" ], spans[0][:children][0][:children][0][:classes]
  end

  test "closing a colour with another colour makes a gradient" do
    assert_equal [ "dn-gradient", "dn-from-4", "dn-to-12" ], classes_of("[c=4]Stebo[/c=12]")[0][:classes]
  end

  test "codes it doesn't understand stay as they were typed" do
    {
      "[x]hi" => "[x]hi",
      "[c=99]hi" => "[c=99]hi",
      "[c]hi" => "[c]hi",
      "[b=2]hi" => "[b=2]hi",
      "[wave=21]hi" => "[wave=21]hi",
      "hi[/b]" => "hi[/b]",
      "[b]hi[/i][/b]" => "hi[/i]"
    }.each { |raw, plain| assert_equal plain, DisplayName.new(raw).plain, raw }
  end

  test "codes left open run to the end" do
    assert_equal [ "dn-c", "dn-c13" ], classes_of("[c=13]pink forever")[0][:classes]
  end

  test "HTML is just more text" do
    name = DisplayName.new("[b]<script>alert(1)</script>[/b]")

    assert_equal "<script>alert(1)</script>", name.plain
    assert_equal "<script>alert(1)</script>", name.spans[0].children[0].text
  end

  test "animations take a delay in tenths of a second" do
    assert_equal [ "dn-anim", "dn-glow" ], classes_of("[glow]hi[/glow]")[0][:classes]
    assert_equal [ "dn-anim", "dn-bounce", "dn-delay-5" ], classes_of("[bounce=5]hi[/bounce]")[0][:classes]
  end

  test "animations that move each letter split the name into letters, numbered" do
    name = DisplayName.new("[glow][wave=5]Hi 👨‍👩‍👧[/wave][/glow]")
    wave = name.spans[0].children[0]

    assert name.letters_split?
    assert_equal [ "dn-anim", "dn-wave", "dn-delay-5" ], wave.classes
    assert_equal [ "H", "i", " ", "👨‍👩‍👧" ], wave.children.map(&:text)
    assert_equal [ "dn-ch", "dn-ch-3" ], wave.children.last.classes
  end

  test "a gradient that's split into letters colours each one by how far along it is" do
    gradient = DisplayName.new("[wave][c=4]abc[/c=12][/wave]").spans[0].children[0]

    assert_includes gradient.classes, "dn-split"
    assert_equal %w[dn-t-0 dn-t-10 dn-t-20], gradient.children.map { it.classes.last }
  end

  test "there's a limit on how deep codes go, and how many animations there are" do
    too_deep = DisplayName.new("[b][i][u][s][glow]deep")
    assert_equal "[glow]deep", too_deep.plain
    assert_includes too_deep.problems, "can only have codes 4 deep"

    too_busy = DisplayName.new("[wave]a[/wave] [glow]b[/glow] [bounce]c[/bounce] [blink]d[/blink] [glow]e")
    assert_equal "a b c d [glow]e", too_busy.plain
    assert_includes too_busy.problems, "can only have 4 animations"

    assert_empty DisplayName.new("[bounce][glow][wave=5][c=13]~*~StEbO~*~").problems
  end

  test "names are measured in characters as people see them" do
    assert_empty DisplayName.new("👨‍👩‍👧" * 40).problems
    assert_includes DisplayName.new("👨‍👩‍👧" * 41).problems.first, "too long"
    assert_empty DisplayName.new("[wave][c=4]#{"x" * 40}[/c=12][/wave]").problems, "codes don't count"
  end

  test "too many accents on one letter (Zalgo text) isn't allowed" do
    assert_empty DisplayName.new("Zoë").problems
    assert_includes DisplayName.new("Z̷̴̢̛͖a").problems, "has too many accents piled on one character"
  end

  test "characters that flip the text's direction, or can't be seen, aren't allowed" do
    assert_includes DisplayName.new("Stebo ‮ollah").problems, "can't change the direction of the text"
    assert_includes DisplayName.new("Ste​bo").problems, "can't have invisible characters in it"
    assert_empty DisplayName.new("👩‍💻 Stebo").problems, "emoji need the zero-width joiner"
  end

  test "names can't look like Daisy or the Glitterbox team" do
    [ "Daisy", "Dаisy", "~*D A I S Y*~", "xXx Daisy xXx", "DaIsY", "GIitterbox", "Glitterbox ADMIN", "Adrnin" ].each do |raw|
      assert_includes DisplayName.new(raw).problems, DisplayName::LOOKALIKE_PROBLEM, raw
    end
    [ "Staffordshire", "badminton queen", "Lily", "~*~xXx StEbO xXx~*~" ].each do |raw|
      assert_empty DisplayName.new(raw).problems, raw
    end
    assert_empty DisplayName.new("Daisy 🐾").problems(allow_looking_like: "daisy")
  end
end
