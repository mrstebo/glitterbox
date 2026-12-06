# The only emails the waitlist sends: confirm your address, you're already on
# it, and the doors are open. Every one has a link to leave the list, and a
# List-Unsubscribe header so mail apps can show their own button.
class WaitlistMailer < ApplicationMailer
  def confirm(entry)
    @entry = entry
    @confirm_url = confirm_waitlist_url(token: entry.generate_token_for(:confirm))
    send_to(entry, subject: "Confirm your place on the Glitterbox waitlist")
  end

  # Joining again with the same address. We don't say so on the page (that
  # would tell anyone who's on the list), so we say it here instead.
  def already_on_the_list(entry)
    @entry = entry
    @confirm_url = confirm_waitlist_url(token: entry.generate_token_for(:confirm)) unless entry.confirmed?
    send_to(entry, subject: "You're already on the Glitterbox waitlist")
  end

  def doors_open(entry)
    @entry = entry
    @signup_url = new_registration_url(username: entry.username)
    send_to(entry, subject: "Glitterbox is open! Come and claim @#{entry.username}")
  end

  private
    def send_to(entry, subject:)
      @leave_url = leave_waitlist_url(token: entry.generate_token_for(:unsubscribe))
      headers["List-Unsubscribe"] = "<#{@leave_url}>"
      headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
      mail(to: entry.email, subject:)
    end
end
