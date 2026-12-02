module Records
  module Details
    class Earning < Base
      def amount = record.amount
      def platform = record.platform
      def sign = '+'
      def amount_color = 'text-emerald-700'
      def status_key = :received
      def edit_route = :edit_earning_path
      def destroy_route = :earning_path

      def label_text
        I18n.t("activerecord.attributes.earning.platforms.#{record.platform}")
      end

      private

      def rows
        [
          [:date, long_date],
          [:platform, label_text],
          [:trips, record.trips_count.to_s],
          [:notes, record.notes]
        ]
      end
    end
  end
end
