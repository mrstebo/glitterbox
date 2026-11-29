# One made-up person for the lab network, with a profile like a real one:
# their own colours, a layout, a song, interests, an About me, and now and
# then a "hack" they found on a forum and were sure would work.
#
# Everything is picked with the Random it's given, so the same seed makes the
# same people every time.
class FriendGraphLab::MadeUpPerson
  WORDS = YAML.load_file(File.expand_path("people.yml", __dir__)).deep_symbolize_keys.freeze

  attr_reader :username, :display_name

  def initialize(random, taken_usernames)
    @random = random
    @name = pick(WORDS[:first_names])
    @username = unique_username(taken_usernames)
    @display_name = make_display_name
  end

  def profile_attributes
    {
      username:,
      display_name:,
      about_me:,
      theme:,
      mood: chance(0.85) ? pick(Profile::MOODS.keys) : nil,
      interests:,
      now_playing_url: chance(0.7) ? song : nil,
      layout:,
      # Some people like being featured; most don't bother.
      show_on_home: chance(0.4),
      # Joined, and last changed, some time in the last three months.
      **dates
    }
  end

  private
    def pick(list) = list[@random.rand(list.size)]
    def chance(probability) = @random.rand < probability
    def fill(text, values) = text.gsub(/%\{(\w+)\}/) { values.fetch(it[2..-2].to_sym) }
    def song = @song ||= pick(WORDS[:songs])
    def band = pick(WORDS[:interests][:music]).split(",").first.gsub(/<[^>]*>/, "").strip

    def unique_username(taken)
      first, second = pick(WORDS[:username_words][:first]), pick(WORDS[:username_words][:second])
      year = 1985 + @random.rand(17)
      candidate = pick([
        "#{first}-#{second}", "#{first}#{second}", "#{first}-#{second}-#{year}", "xx-#{first}-#{second}-xx",
        "#{@name.downcase}-#{first}", "lil-#{first}-#{second}", "#{first}#{second}#{@random.rand(100)}"
      ])
      candidate = "#{candidate.first(22)}-#{taken.size}" while taken.include?(candidate) || !candidate.match?(Profile::USERNAME_FORMAT)
      taken << candidate
      candidate
    end

    def make_display_name
      names = { name: @name, upper: @name.upcase, alternating: @name.chars.each_with_index.map { |c, i| i.even? ? c.upcase : c.downcase }.join }
      fill(pick(chance(0.02) ? WORDS[:hacked_display_names] : WORDS[:display_name_styles]), names)
    end

    def dates
      joined = @random.rand(90).days.ago - @random.rand(86_400).seconds
      { created_at: joined, updated_at: joined + @random.rand(Time.current - joined) }
    end

    def theme
      accent, text, background = pick(WORDS[:palettes])
      { accent:, text:, background:, font: pick(ProfileTheme::FONTS.keys), pattern: pick(ProfileTheme::PATTERNS.keys) }
    end

    def interests
      WORDS[:interests].keys.select { chance(0.6) }.to_h { [ it.to_s, pick(WORDS[:interests][it]) ] }
    end

    # Any template, with the widgets shuffled between its sections. Some
    # people hide a widget or two, but never the About me they wrote.
    def layout
      template = pick(ProfileLayout::TEMPLATES.keys)
      widgets = ProfileLayout::WIDGETS.keys.shuffle(random: @random)
      widgets -= (widgets - [ "about_me" ]).sample(1 + @random.rand(2), random: @random) if chance(0.3)
      sections = ProfileLayout::TEMPLATES[template]["sections"]
      if sections.size == 1
        { template:, sections: { "main" => widgets } }
      else
        side = widgets.first(1 + @random.rand(2))
        { template:, sections: { "side" => side, "main" => widgets - side } }
      end
    end

    def about_me
      parts = WORDS[:about_me]
      values = { name: @name, username:, town: pick(WORDS[:towns]), band:, age: 14 + @random.rand(12), song: }
      html = [ pick(parts[:greetings]), pick(parts[:facts]) ]
      html << pick(parts[:quotes]) if chance(0.4)
      html << pick(parts[:edgy]) if chance(0.05)
      html << pick(parts[:links]) if chance(0.4)
      html << pick(parts[:rules]) if chance(0.3)
      html << hack if chance(0.25)
      html << pick(parts[:sign_offs])
      fill(html.join("\n"), values)
    end

    # The words around the trick are theirs, so they're escaped like any text.
    def hack
      trick = pick(WORDS[:hacks])
      "<p>#{ERB::Util.html_escape(trick[:says])}</p>\n#{trick[:html]}"
    end
end
