# Plain pages that don't belong to anything else.
class PagesController < InertiaController
  allow_unauthenticated_access

  def privacy
    render inertia: "pages/privacy"
  end
end
