module Chat
  module Summaries
    class Maintenance < Base
      def call
        km = @params['done_km'] ? " aos #{@params['done_km']} km" : ''
        I18n.t('chat.preview.maintenance', name: @params['name'].to_s, km: km)
      end
    end
  end
end
