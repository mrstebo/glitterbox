require "application_system_test_case"

# Temporary: why do clicks in the editor sometimes not land on CI?
class ZzClickDebugTest < ApplicationSystemTestCase
  test "click debug" do
    sign_in_through_the_browser(users(:one))
    visit_the_editor
    wide = evaluate_script(<<~JS)
      (() => { const w = document.documentElement.clientWidth;
        return [...document.querySelectorAll('body *')].filter(e => e.getBoundingClientRect().right > w + 1)
          .slice(0, 8).map(e => e.tagName + '.' + e.className + ' right=' + Math.round(e.getBoundingClientRect().right) + ' w=' + Math.round(e.getBoundingClientRect().width)) })()
    JS
    puts "WIDE: #{wide.inspect}"
    puts "SCROLLX: #{evaluate_script('scrollX')}"
    label = find("label.template", text: "Sidebar on the right")
    label.click
    sleep 0.5
    puts "AFTER CAPYBARA CLICK: #{evaluate_script("document.querySelector('input[name=layout-template]:checked')?.value")} scrollX=#{evaluate_script('scrollX')}"
    execute_script("[...document.querySelectorAll('label.template')].find(x => x.textContent.includes('right')).click()")
    sleep 0.5
    puts "AFTER JS CLICK: #{evaluate_script("document.querySelector('input[name=layout-template]:checked')?.value")}"
    page.driver.browser.action.move_to(label.native).click.perform
    sleep 0.5
    puts "LISTENERS: #{evaluate_script("typeof document.querySelector('input[name=layout-template][value=sidebar-left]')?.onchange")}"
  end
end
