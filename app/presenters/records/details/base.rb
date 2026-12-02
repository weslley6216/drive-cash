module Records
  module Details
    class Base
      include Formatting

      attr_reader :record

      def initialize(record)
        @record = record
      end

      def platform = nil
      def category = nil
      def sign = '−'
      def amount_color = 'text-red-700'

      def fields
        rows.filter_map do |key, value|
          { label: I18n.t("records.show_view.fields.#{key}"), value: value } if value.present?
        end
      end

      def created_text
        I18n.t('records.show_view.created_at',
               date: I18n.l(record.created_at, format: :day_abbr_year),
               time: I18n.l(record.created_at, format: :hour_minute))
      end

      private

      def long_date
        I18n.l(record.date, format: :weekday_long).upcase_first
      end
    end
  end
end
