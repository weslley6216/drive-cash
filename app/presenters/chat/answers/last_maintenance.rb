module Chat
  module Answers
    class LastMaintenance
      def initialize(data)
        @data = data
      end

      def call
        return I18n.t('chat.answer.no_data') unless @data

        "Última #{@data.name}: #{@data.last_done_km} km"
      end
    end
  end
end
