module Notifications
  module Presenters
    Row = Data.define(:notification, :title, :body, :icon, :palette_key, :path, :frame, :inline_action) do
      def destination(via)
        case via
        when 'inline' then inline_action ? inline_action.path : path
        when 'push' then push_destination
        else path
        end
      end

      private

      def push_destination
        return path unless inline_action
        return inline_action.path unless inline_action.frame == 'modal'

        "#{path}#{path.include?('?') ? '&' : '?'}#{{ modal: inline_action.path }.to_query}"
      end
    end

    InlineAction = Data.define(:label, :path, :frame)

    def self.present(notification)
      const_get(notification.kind.camelize, false).new(notification).call
    end
  end
end
