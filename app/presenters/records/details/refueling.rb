module Records
  module Details
    class Refueling < Base
      def amount = record.total_amount
      def category = 'fuel'
      def status_key = :paid
      def edit_route = :edit_refueling_path
      def destroy_route = :refueling_path

      def label_text
        I18n.t('records.show_view.refueling')
      end

      private

      def rows
        [
          [:date, long_date],
          [:station, record.vendor],
          [:odometer, odometer_text],
          [:liters, liters_text],
          [:price_per_liter, record.price_per_liter&.then { |price| format_currency(price) }],
          [:tank, I18n.t("records.show_view.tank.#{record.full_tank? ? 'full' : 'partial'}")]
        ]
      end

      def odometer_text
        return if record.odometer_km.nil?

        I18n.t('records.show_view.odometer', km: number_with_delimiter(record.odometer_km, delimiter: '.'))
      end

      def liters_text
        return if record.liters.nil?

        I18n.t('records.show_view.liters', liters: number_with_precision(record.liters, precision: 1, separator: ',', delimiter: '.'))
      end
    end
  end
end
