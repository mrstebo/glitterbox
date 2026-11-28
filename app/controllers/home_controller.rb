class HomeController < InertiaController
  allow_unauthenticated_access

  def index
    render inertia: "home/index"
  end
end
