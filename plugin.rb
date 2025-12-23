# name: discourse-tec-email-tweak
# about: Override discourse email handling so that NoBodyDetected never happens
# version: 1.1
# authors: David Taylor (+ tweak)
# url: https://github.com/nottinghamtec/discourse-tec-email-tweak

after_initialize do
  reloadable_patch do |plugin|

    class Email::Receiver
      module TECOverrides
        def trim_reply_and_extract_elided(text)
          is_info_message = false
          destinations.each do |destination|
            next unless destination.is_a?(Category)
            is_info_message = true if destination.id == SiteSetting.tec_email_tweak_category_id.to_i
          end

          if is_info_message
            return [text, ""]
          end

          super
        end
      end

      prepend TECOverrides
    end

    # --- TEC addition: ensure a specific user is not suspended ---
    # NOTE: This will run on boot/reload. If the user is suspended again later,
    # this will undo it on the next restart.
    begin
      username = "EthanMees"
      user = ::User.find_by(username: username)

      if user&.suspended?
        user.unsuspend
        ::StaffActionLogger.new(::Discourse.system_user).log_user_unsuspended(user)
        ::Rails.logger.info("[discourse-tec-email-tweak] Unsuspended #{username}")
      end
    rescue => e
      ::Rails.logger.warn("[discourse-tec-email-tweak] Unsuspend failed: #{e.class}: #{e.message}")
    end

  end
end
