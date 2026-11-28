# GET /theme.css on a profile host: the custom properties for a theme's colours,
# plus each Top 8 friend's colours for their tile (from their own saved theme).
# Everything goes through ProfileTheme, so only valid #rrggbb values ever end up
# in the CSS, and anything else falls back to the default theme.
class ThemesController < ProfileHostController
  def show
    theme = ProfileTheme.load(params.permit(*ProfileTheme.attribute_names).to_h)
    theme = ProfileTheme.new unless theme.valid?

    expires_in 1.year, public: true
    render plain: stylesheet_for(theme) + friend_tiles, content_type: "text/css"
  end

  private
    # Usernames are DNS labels (letters, numbers and dashes), so they're safe to
    # use in an attribute selector. Anything else is ignored.
    def friend_tiles
      usernames = params[:friends].to_s.split(",").grep(Profile::USERNAME_FORMAT).first(TopFriend::LIMIT)
      Profile.where(username: usernames).map do |friend|
        theme = friend.theme.valid? ? friend.theme : ProfileTheme.new
        %(.glitterbox-profile .top-friend[data-friend="#{friend.username}"] { --tile-accent: #{theme.accent}; --tile-background: #{theme.background}; }\n)
      end.join
    end

    def stylesheet_for(theme)
      properties = theme.css_variables.map { |name, value| "  #{name}: #{value};" }
      ".glitterbox-profile {\n#{properties.join("\n")}\n}\n"
    end
end
