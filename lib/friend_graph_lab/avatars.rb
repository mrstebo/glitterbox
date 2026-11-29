# Cartoon profile pictures for the made-up people: a couple of dozen of them,
# drawn as SVG and stored once. Lots of people share each one, so there are
# only a few files (and a few resized copies) however big the network gets.
class FriendGraphLab::Avatars
  FILENAME_PREFIX = "glitterbox-lab-avatar-"
  SKIN = %w[#ffdbac #f1c27d #e0ac69 #c68642 #8d5524 #5c3a1e].freeze
  HAIR = %w[#1a1a1a #6b3e26 #e6c36a #ff4fa3 #8a2be2 #00c2d1 #39d353 #d7263d].freeze
  STYLES = %i[fringe spiky bob buzz mohawk bun].freeze

  def initialize(count: 24, seed: 8)
    @count = count
    @random = Random.new(seed)
  end

  # The blobs, made the first time and reused after that.
  def blobs
    Array.new(@count) do |n|
      filename = "#{FILENAME_PREFIX}#{n + 1}.png"
      ActiveStorage::Blob.find_by(filename:) ||
        ActiveStorage::Blob.create_and_upload!(io: StringIO.new(png(n)), filename:, content_type: "image/png")
    end
  end

  private
    def pick(list) = list[@random.rand(list.size)]

    def png(number)
      accent, _, background = FriendGraphLab::MadeUpPerson::WORDS[:palettes][number % FriendGraphLab::MadeUpPerson::WORDS[:palettes].size]
      svg = svg(accent, background, pick(SKIN), pick(HAIR), STYLES[number % STYLES.size])
      with_svg_allowed { Vips::Image.new_from_buffer(svg, "").write_to_buffer(".png") }
    end

    # Active Storage turns off libvips' "untrusted" loaders, SVG among them,
    # because they aren't safe for files people upload. These SVGs are ours,
    # drawn just above, so allow them for a moment and then turn them off again.
    def with_svg_allowed
      Vips.block_untrusted(false)
      yield
    ensure
      Vips.block_untrusted(true)
    end

    def svg(accent, background, skin, hair, style)
      <<~SVG
        <svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 400 400">
          <defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#{background}"/><stop offset="1" stop-color="#{accent}" stop-opacity="0.55"/></linearGradient></defs>
          <rect width="400" height="400" fill="url(#bg)"/>
          #{(1..5).map { |i| %(<line x1="0" y1="#{300 + i * 20}" x2="400" y2="#{300 + i * 20}" stroke="#{accent}" stroke-opacity="0.35" stroke-width="2"/>) }.join}
          <ellipse cx="200" cy="400" rx="130" ry="95" fill="#{accent}"/>
          <rect x="178" y="270" width="44" height="50" fill="#{skin}"/>
          #{hair_behind(style, hair)}
          <circle cx="200" cy="200" r="90" fill="#{skin}"/>
          #{eyes}
          #{mouth}
          #{hair_front(style, hair)}
        </svg>
      SVG
    end

    def eyes
      if @random.rand < 0.25 # sunglasses
        %(<rect x="135" y="180" width="56" height="30" rx="8" fill="#111"/><rect x="209" y="180" width="56" height="30" rx="8" fill="#111"/><rect x="191" y="190" width="18" height="6" fill="#111"/>)
      else
        %(<circle cx="168" cy="195" r="9" fill="#1a1a1a"/><circle cx="232" cy="195" r="9" fill="#1a1a1a"/><circle cx="171" cy="192" r="3" fill="#fff"/><circle cx="235" cy="192" r="3" fill="#fff"/>)
      end
    end

    def mouth
      pick([
        %(<path d="M165,235 Q200,270 235,235" fill="none" stroke="#1a1a1a" stroke-width="7" stroke-linecap="round"/>),
        %(<path d="M170,245 L230,245" stroke="#1a1a1a" stroke-width="7" stroke-linecap="round"/>),
        %(<path d="M170,238 Q200,275 230,238 Z" fill="#7a1f2b"/>)
      ])
    end

    def hair_behind(style, hair)
      case style
      when :bob then %(<path d="M105,205 Q100,95 200,90 Q300,95 295,205 L295,290 L105,290 Z" fill="#{hair}"/>)
      when :bun then %(<circle cx="200" cy="92" r="38" fill="#{hair}"/>)
      else ""
      end
    end

    def hair_front(style, hair)
      case style
      when :fringe then %(<path d="M108,190 Q110,100 205,100 Q290,105 292,170 Q240,150 150,215 Q125,230 108,190 Z" fill="#{hair}"/>)
      when :spiky then %(<path d="M112,175 L120,110 L145,140 L160,90 L185,130 L200,80 L215,130 L240,90 L255,140 L280,110 L288,175 Q200,130 112,175 Z" fill="#{hair}"/>)
      when :bob then %(<path d="M112,170 Q120,105 200,105 Q280,105 288,170 Q200,140 112,170 Z" fill="#{hair}"/>)
      when :buzz then %(<path d="M113,180 Q115,110 200,110 Q285,110 287,180 Q200,150 113,180 Z" fill="#{hair}" fill-opacity="0.85"/>)
      when :mohawk then %(<path d="M180,140 L185,50 L200,70 L215,50 L220,140 Z" fill="#{hair}"/>)
      when :bun then %(<path d="M112,170 Q120,110 200,110 Q280,110 288,170 Q200,145 112,170 Z" fill="#{hair}"/>)
      end
    end
end
