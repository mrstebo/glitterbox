require "application_system_test_case"

# Temporary: why do clicks in the editor sometimes not land on CI?
class ZzClickDebugTest < ApplicationSystemTestCase
  test "click debug" do
    sign_in_through_the_browser(users(:one))
    misses = 0
    10.times do |i|
      visit_the_editor
      label = find("label.template", text: "Sidebar on the right")
      execute_script("arguments[0].__probe = #{i}", label)
      info_before = evaluate_script(<<~JS)
        (() => { const l = [...document.querySelectorAll('label.template')].find(x => x.textContent.includes('right'));
          l.scrollIntoView({block: 'center'}); const r = l.getBoundingClientRect();
          const el = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
          return { rect: [Math.round(r.x), Math.round(r.y), Math.round(r.width), Math.round(r.height)], hit: el && (el.tagName + '.' + el.className), scrollW: document.documentElement.scrollWidth, clientW: document.documentElement.clientWidth, inner: [innerWidth, innerHeight] } })()
      JS
      label.click
      sleep 0.5
      checked = evaluate_script("document.querySelector('input[name=layout-template]:checked')?.value")
      same = evaluate_script("[...document.querySelectorAll('label.template')].find(x => x.textContent.includes('right'))?.__probe")
      if checked != "sidebar-right"
        misses += 1
        puts "MISS #{i}: checked=#{checked} same_element=#{same.inspect} before=#{info_before.inspect}"
      else
        puts "ok #{i}: before=#{info_before.inspect}"
      end
    end
    puts "MISSES: #{misses}/10"
  end
end
