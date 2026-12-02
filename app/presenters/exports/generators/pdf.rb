require 'prawn'
require 'prawn/table'

module Exports
  module Generators
    class Pdf
      include Labels
      include Formatting

      File = Data.define(:io, :filename, :content_type)

      FONT_FAMILY = 'DejaVuSans'.freeze
      FONT_FILES = {
        normal: Rails.root.join('vendor/fonts/DejaVuSans.ttf').to_s,
        bold:   Rails.root.join('vendor/fonts/DejaVuSans-Bold.ttf').to_s
      }.freeze

      def self.call(payload:)
        new(payload: payload).call
      end

      def initialize(payload:)
        @payload = payload
      end

      def call
        document = Prawn::Document.new(margin: 36)
        use_embedded_font(document)
        render_header(document)
        render_section(document, I18n.t('exports.report.sections.earnings'), earning_table)
        render_section(document, I18n.t('exports.report.sections.expenses'), expense_table)
        render_section(document, I18n.t('exports.report.sections.refuelings'), refueling_table)
        render_section(document, I18n.t('exports.report.sections.maintenances'), maintenance_table)
        render_totals(document)

        io = StringIO.new(document.render)
        File.new(io: io, filename: "drivecash-export-#{Time.current.to_i}.pdf", content_type: 'application/pdf')
      end

      private

      def use_embedded_font(document)
        document.font_families.update(FONT_FAMILY => FONT_FILES)
        document.font(FONT_FAMILY)
      end

      def render_header(document)
        document.text I18n.t('exports.report.title'), size: 18, style: :bold
        document.move_down 6
        document.text I18n.t('exports.report.generated_at', datetime: I18n.l(Time.current, format: :long)), size: 10
        document.move_down 16
      end

      def render_section(document, label, table_data)
        return if table_data.size <= 1

        document.text label, size: 13, style: :bold
        document.move_down 4
        document.table(table_data, header: true, cell_style: { size: 9, padding: 4 }) do
          row(0).font_style = :bold
          row(0).background_color = 'EEEEEE'
        end
        document.move_down 14
      end

      def earning_table
        rows = @payload.earnings.map do |earning|
          [I18n.l(earning[:date]), platform_label(earning[:platform]), format('%.2f', earning[:amount]), earning[:trips_count].to_s]
        end

        [I18n.t('exports.report.headers.earnings')] + rows
      end

      def expense_table
        rows = @payload.expenses.map do |expense|
          [I18n.l(expense[:date]), expense_category_label(expense[:category]), expense[:vendor].to_s, format('%.2f', expense[:amount])]
        end

        [I18n.t('exports.report.headers.expenses')] + rows
      end

      def refueling_table
        rows = @payload.refuelings.map do |refueling|
          [I18n.l(refueling[:date]), refueling[:vendor].to_s, refueling[:liters].to_s, format('%.2f', refueling[:total_amount])]
        end

        [I18n.t('exports.report.headers.refuelings')] + rows
      end

      def maintenance_table
        rows = @payload.maintenances.map do |maintenance|
          [maintenance_category_label(maintenance[:category]), maintenance[:interval_km].to_s, maintenance[:last_done_km].to_s]
        end

        [I18n.t('exports.report.headers.maintenances')] + rows
      end

      def render_totals(document)
        document.text I18n.t('exports.report.totals.title'), size: 13, style: :bold
        document.move_down 4
        rows = [
          [I18n.t('exports.report.totals.earnings'), format_currency(@payload.totals[:earnings])],
          [I18n.t('exports.report.totals.expenses'), format_currency(@payload.totals[:expenses])],
          [I18n.t('exports.report.totals.profit'), format_currency(@payload.totals[:profit])],
          [I18n.t('exports.report.totals.count'), @payload.totals[:count].to_s]
        ]
        document.table(rows, cell_style: { size: 10, padding: 4 })
      end
    end
  end
end
