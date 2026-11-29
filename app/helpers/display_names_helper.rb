module DisplayNamesHelper
  # A display name with its colours, gradients and animations, as spans with
  # classes from display_names.css. The text is escaped like any other text.
  def display_name_tag(profile, **options)
    name = profile.display_name_parsed
    drawn = safe_join(name.spans.map { display_name_span(it) })
    return tag.span(drawn, class: "display-name", **options) unless name.letters_split?

    # One span per letter would be read out one letter at a time, so screen
    # readers get the plain name instead.
    tag.span(class: "display-name", **options) do
      tag.span(drawn, aria: { hidden: true }) + tag.span(name.plain, class: "dn-sr")
    end
  end

  private
    def display_name_span(span)
      content = span.text || safe_join(span.children.map { display_name_span(it) })
      span.classes.empty? ? content : tag.span(content, class: span.classes)
    end
end
