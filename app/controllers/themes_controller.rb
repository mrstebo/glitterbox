# GET /theme.css on a profile host: the custom properties for a theme's colours.
# Everything goes through ProfileTheme, so only valid #rrggbb values ever end up
# in the CSS, and anything else falls back to the default theme.
class ThemesController < ProfileHostController
  def show
    theme = ProfileTheme.load(params.permit(*ProfileTheme.attribute_names).to_h)
    theme = ProfileTheme.new unless theme.valid?

    expires_in 1.year, public: true
    render plain: stylesheet_for(theme), content_type: "text/css"
  end

  private
    def stylesheet_for(theme)
      properties = theme.css_variables.map { |name, value| "  #{name}: #{value};" }
      ".glitterbox-profile {\n#{properties.join("\n")}\n}\n"
    end
end
