module Records
  module Details
    class Expense < Base
      def amount = record.amount
      def category = record.category
      def status_key = record.paid? ? :paid : :pending
      def edit_route = :edit_expense_path
      def destroy_route = :expense_path

      def label_text
        I18n.t("activerecord.attributes.expense.categories.#{record.category}")
      end

      private

      def rows
        [
          [:date, long_date],
          [:vendor, record.vendor],
          [:description, record.description],
          [:installment, installment_text]
        ]
      end

      def installment_text
        return unless record.installment?

        I18n.t('records.show_view.installment', number: record.installment_number, count: record.installment_count)
      end
    end
  end
end
