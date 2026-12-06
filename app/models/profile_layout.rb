# How a profile's widgets are arranged: one of a few templates, each with named
# sections, and an ordered list of widgets in each section.
#
# Like everything else people can customise, it's an allowlist. But where a bad
# theme colour is an error, a layout is simply tidied up: unknown templates fall
# back to one column, and unknown, repeated or misplaced widgets are dropped.
class ProfileLayout
  TEMPLATES = {
    "single" => { "label" => "One column", "sections" => %w[main] },
    "sidebar-left" => { "label" => "Sidebar on the left", "sections" => %w[side main] },
    "sidebar-right" => { "label" => "Sidebar on the right", "sections" => %w[main side] }
  }.freeze

  SECTIONS = { "main" => "Main", "side" => "Sidebar" }.freeze

  WIDGETS = {
    "mood" => "Mood",
    "about_me" => "About me",
    "interests" => "Interests",
    "now_playing" => "Now playing",
    "top_friends" => "Top 8",
    "competitions" => "Competitions"
  }.freeze

  DEFAULT = { "template" => "single", "sections" => { "main" => %w[mood about_me top_friends interests now_playing] } }.freeze

  attr_reader :template, :sections

  def self.load(values)
    values = values.to_h.deep_stringify_keys
    return load(DEFAULT) if values.empty?

    template = TEMPLATES.key?(values["template"]) ? values["template"] : "single"
    seen = Set.new
    sections = TEMPLATES[template]["sections"].index_with do |section|
      Array(values.dig("sections", section)).map(&:to_s).select { |widget| WIDGETS.key?(widget) && seen.add?(widget) }
    end

    new(template, sections)
  end

  def initialize(template, sections)
    @template = template
    @sections = sections
  end

  # Widgets that aren't in any section.
  def hidden = WIDGETS.keys - sections.values.flatten

  def to_h = { "template" => template, "sections" => sections }
end
