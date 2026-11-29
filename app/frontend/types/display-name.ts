// A display name as the server draws it (see app/models/display_name.rb):
// spans with classes from display_names.css, holding text or more spans.
// The browser never parses the codes itself.
export type NameSpan = { classes: string[]; text?: string; children?: NameSpan[] }

export type RichName = {
  plain: string
  spans: NameSpan[]
  // True when an animation has split the letters into their own spans.
  letters_split: boolean
}
