# A display name, Messenger Plus! style: plain text with little codes in it.
#
#   [b]bold[/b] [i]italic[/i] [u]underlined[/u] [s]struck out[/s]
#   [c=4]red[/c]               one of Plus!'s 16 colours
#   [c=4]red to blue[/c=12]    a gradient
#   [wave]Stebo[/wave]          and other animations, with an optional delay
#   [glow][wave=5]...[/wave][/glow]   in tenths of a second, nested
#
# The codes are parsed into a tree and never turned into HTML by hand. Every
# style becomes a CSS class from a fixed list (profiles' CSP forbids inline
# styles), and the text is always escaped. A code we don't understand is just
# text, the way Plus! names looked to people without the add-on.
class DisplayName
  COLOURS = %w[
    #ffffff #000000 #00007f #009300 #ff0000 #7f0000 #9c009c #fc7f00
    #ffff00 #00fc00 #009393 #00ffff #0000fc #ff00ff #7f7f7f #d2d2d2
  ].freeze
  STYLES = %w[b i u s].freeze
  ANIMATIONS = %w[wave rainbow glow bounce shake blink].freeze
  PER_LETTER = %w[wave rainbow].freeze # these move each letter on its own

  MAX_DEPTH = 4
  MAX_ANIMATIONS = 4
  MAX_DELAY = 20 # tenths of a second
  MAX_LETTERS = 40
  MAX_RAW = 200
  MAX_MARKS = 4

  # Characters that flip the direction of text (they can make a name read
  # differently from how it's stored), and characters you can't see at all.
  # The zero-width joiner is fine: emoji like 👨‍👩‍👧 need it.
  DIRECTION_CONTROLS = /[\u202A-\u202E\u2066-\u2069\u200E\u200F]/
  INVISIBLE = /[\u200B\u2060\uFEFF\u00AD\p{Cc}\u2028\u2029]/

  RESERVED = %w[daisy glitterbox admin administrator moderator support staff official].freeze
  LOOKALIKE_PROBLEM = "can't look like Daisy or the Glitterbox team"

  CODE = /\[(\/?)([a-z]+)(?:=(\d{1,2}))?\]/i

  Text = Data.define(:text)
  Node = Data.define(:kind, :value, :children)
  # What the views draw: a span with some classes, holding text or more spans.
  Span = Data.define(:classes, :text, :children) do
    def as_json(*) = { classes:, text:, children: children&.map(&:as_json) }.compact
  end

  attr_reader :raw, :nodes

  def initialize(raw)
    @raw = raw.to_s
    @nodes = parse
  end

  def plain = text_of(nodes)

  # Animations that move letters one at a time split them into their own
  # spans, which a screen reader would spell out. Views show the plain name to
  # screen readers instead when this is true.
  def letters_split? = splits_letters?(nodes)

  def spans
    @letter = nil
    @gradient = nil
    to_spans(nodes)
  end

  # The checks a name has to pass, as error messages (none means it's fine).
  # The rules are about the plain text people see, not the codes around it.
  def problems(allow_looking_like: nil)
    text = plain
    letters = text.grapheme_clusters
    [
      ("can't be blank" if text.strip.empty?),
      ("can only have codes #{MAX_DEPTH} deep" if @over_limits.include?(:depth)),
      ("can only have #{MAX_ANIMATIONS} animations" if @over_limits.include?(:animations)),
      ("is too long (#{MAX_LETTERS} characters at most, not counting codes)" if letters.size > MAX_LETTERS),
      ("is too long (#{MAX_RAW} characters at most, including codes)" if raw.length > MAX_RAW),
      ("has too many accents piled on one character" if letters.any? { it.scan(/\p{M}/).size > MAX_MARKS }),
      ("can't change the direction of the text" if raw.match?(DIRECTION_CONTROLS)),
      ("can't have invisible characters in it" if raw.match?(INVISIBLE)),
      (LOOKALIKE_PROBLEM if looks_like_someone_else?(text, allow_looking_like))
    ].compact
  end

  # The "skeleton" of some text: what it looks like, with lookalike characters
  # mapped to one of them, and spaces and symbols taken out.
  def self.skeleton(text)
    Unicode::Confusable.skeleton(text.unicode_normalize(:nfkc)).downcase.gsub(/[^\p{L}\p{N}]/, "")
  end

  private
    def splits_letters?(list)
      list.any? { it.is_a?(Node) && (PER_LETTER.include?(it.kind) || splits_letters?(it.children)) }
    end

    # Names that would let someone pass themselves off as Daisy, or as us. We
    # compare "skeletons": Unicode's way of mapping characters that look alike
    # (Cyrillic а and Latin a, rn and m) to the same thing. Each word is checked,
    # and so is the whole name with the spaces and symbols taken out, which
    # catches "~*D A I S Y*~". Words that just contain one ("Staffordshire",
    # "badminton") are fine.
    def looks_like_someone_else?(text, allowed)
      # Lookalikes depend on case (a capital I looks like l, a small one doesn't),
      # so compare a few cases of each.
      reserved = (RESERVED - [ allowed ]).flat_map { [ it, it.upcase, it.capitalize ] }.map { self.class.skeleton(it) }
      pieces = text.split(/[^\p{L}\p{M}\p{N}]+/) << text
      pieces.flat_map { [ it, it.downcase ] }.map { self.class.skeleton(it) }.intersect?(reserved)
    end

    # A stack of open codes. Text goes into whichever is on top.
    def parse
      @over_limits = Set.new
      root = { kind: :root, children: [] }
      stack = [ root ]
      animations = 0
      position = 0

      raw.scan(CODE) do
        match = Regexp.last_match
        add_text(stack.last, raw[position...match.begin(0)])
        position = match.end(0)
        closing, name, value = match[1] == "/", match[2].downcase, match[3]&.to_i

        if closing
          if (closed = close(stack, name, value))
            stack.pop
            stack.last[:children] << closed
          else
            add_text(stack.last, match[0])
          end
        elsif (kind = opening_kind(name, value)).nil?
          add_text(stack.last, match[0])
        elsif stack.size > MAX_DEPTH
          # Over a limit, a code is shown as text, and the name won't save
          # (see #problems), so nobody's surprised by stray brackets.
          @over_limits << :depth
          add_text(stack.last, match[0])
        elsif ANIMATIONS.include?(kind) && (animations += 1) > MAX_ANIMATIONS
          @over_limits << :animations
          add_text(stack.last, match[0])
        else
          stack << { kind:, value: kind == "colour" || ANIMATIONS.include?(kind) ? value.to_i : nil, children: [] }
        end
      end
      add_text(stack.last, raw[position..])

      # Codes left open run to the end of the name.
      stack.pop.then { stack.last[:children] << build(it) } while stack.size > 1
      root[:children]
    end

    def opening_kind(name, value)
      case name
      when *STYLES then name if value.nil?
      when "c" then "colour" if value && value < COLOURS.size
      when *ANIMATIONS then name if value.nil? || value <= MAX_DELAY
      end
    end

    # A closing code only closes the code that's open on top. [/c=12] closes a
    # colour and turns it into a gradient.
    def close(stack, name, value)
      open = stack.last
      return if open[:kind] == :root

      if name == "c" && open[:kind] == "colour"
        if value.nil?
          build(open)
        elsif value < COLOURS.size
          Node.new(kind: "gradient", value: [ open[:value], value ], children: open[:children])
        end
      elsif open[:kind] == name && value.nil?
        build(open)
      end
    end

    def build(open) = Node.new(kind: open[:kind], value: open[:value], children: open[:children])

    def add_text(node, text)
      return if text.nil? || text.empty?

      if node[:children].last.is_a?(Text)
        node[:children][-1] = Text.new(text: node[:children].last.text + text)
      else
        node[:children] << Text.new(text:)
      end
    end

    def text_of(list) = list.sum("") { it.is_a?(Text) ? it.text : text_of(it.children) }

    def to_spans(list)
      list.flat_map do |node|
        next text_spans(node.text) if node.is_a?(Text)

        classes = classes_for(node)
        started_letters = @letter.nil? && PER_LETTER.include?(node.kind)
        @letter = 0 if started_letters
        # A gradient is painted behind the text (background-clip: text), and
        # that can't reach letters that have been split off to move on their
        # own. So when that happens, each letter gets its own colour instead,
        # mixed between the two ends by how far along the gradient it is.
        split_gradient = node.kind == "gradient" && @gradient.nil? && (@letter || splits_letters?(node.children))
        counting_for_gradient = split_gradient && @letter.nil?
        if split_gradient
          @gradient = { position: 0, length: text_of(node.children).grapheme_clusters.size }
          @letter = 0 if counting_for_gradient
          classes += [ "dn-split" ]
        end

        children = to_spans(node.children)
        @letter = nil if started_letters || counting_for_gradient
        @gradient = nil if split_gradient
        [ Span.new(classes:, text: nil, children:) ]
      end
    end

    def text_spans(text)
      return [ Span.new(classes: [], text:, children: nil) ] unless @letter

      letters(text)
    end

    # Each letter (a grapheme, so 👨‍👩‍👧 stays whole) gets its position as a class,
    # which the CSS turns into a stagger. Positions stop at the length limit.
    # In a split gradient, it also gets how far along the gradient it is, in
    # 5% steps: dn-t-0 to dn-t-20.
    def letters(text)
      text.grapheme_clusters.map do |letter|
        classes = [ "dn-ch", "dn-ch-#{[ @letter, MAX_LETTERS - 1 ].min}" ]
        @letter += 1
        if @gradient
          steps = @gradient[:length] > 1 ? (@gradient[:position] * 20.0 / (@gradient[:length] - 1)).round : 0
          classes << "dn-t-#{steps}"
          @gradient[:position] += 1
        end
        Span.new(classes:, text: letter, children: nil)
      end
    end

    def classes_for(node)
      case node.kind
      when *STYLES then [ "dn-#{node.kind}" ]
      when "colour" then [ "dn-c", "dn-c#{node.value}" ]
      when "gradient" then [ "dn-gradient", "dn-from-#{node.value[0]}", "dn-to-#{node.value[1]}" ]
      else [ "dn-anim", "dn-#{node.kind}", ("dn-delay-#{node.value}" if node.value.positive?) ].compact
      end
    end
end
