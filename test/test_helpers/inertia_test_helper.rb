module InertiaTestHelper
  # The headers Inertia sends when a page asks for just some of its props:
  # a partial reload, or fetching deferred props after the page has loaded.
  def inertia_partial(component, *props)
    {
      "X-Inertia" => "true",
      "X-Inertia-Version" => InertiaRails.configuration.version.to_s,
      "X-Inertia-Partial-Component" => component,
      "X-Inertia-Partial-Data" => props.join(",")
    }
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include InertiaTestHelper
end
