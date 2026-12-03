module Notifications
  class PreferenceRowComponent < ApplicationComponent
    include Phlex::Rails::Helpers::FormWith

    def initialize(row:, first:)
      @row = row
      @first = first
    end

    def view_template
      div(class: row_classes) do
        render IconTileComponent.new(icon: @row.icon, palette_key: @row.palette_key, dimmed: !@row.enabled)
        content
        toggle
      end
    end

    private

    def row_classes
      class_names('flex items-start gap-3 px-4 py-3.5', ('border-t border-slate-100' unless @first))
    end

    def content
      div(class: 'flex-1 min-w-0') do
        p(class: title_classes) { @row.title }
        p(class: 'text-xs text-slate-500 mt-0.5 leading-snug') { @row.rule }
      end
    end

    def title_classes
      class_names('text-sm font-semibold', @row.enabled ? 'text-slate-800' : 'text-slate-500')
    end

    def toggle
      div(class: 'pt-1.5') do
        form_with(url: notification_preferences_path, method: :patch, data: { controller: 'auto-submit' }) do
          input(type: 'hidden', name: 'kind', value: @row.kind)
          input(type: 'hidden', name: 'enabled', value: 'false')
          toggle_control
        end
      end
    end

    def toggle_control
      render Notifications::ToggleSwitchComponent.new(checked: @row.enabled, aria_label: @row.title, name: 'enabled',
                                                      value: 'true', data: { action: 'change->auto-submit#submit' })
    end
  end
end
