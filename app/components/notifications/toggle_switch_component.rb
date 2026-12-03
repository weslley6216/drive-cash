module Notifications
  class ToggleSwitchComponent < ApplicationComponent
    def initialize(checked:, aria_label:, name: nil, value: nil, data: {})
      @checked = checked
      @aria_label = aria_label
      @name = name
      @value = value
      @data = data
    end

    def view_template
      label(class: 'relative w-11 h-6 rounded-full flex-shrink-0 block') do
        input(**input_attributes)
        span(class: 'absolute inset-0 rounded-full transition bg-slate-300 peer-checked:bg-blue-600 ' \
                     'peer-focus-visible:ring-2 peer-focus-visible:ring-blue-400 peer-focus-visible:ring-offset-2')
        span(class: 'absolute top-0.5 left-0.5 w-5 h-5 rounded-full bg-white shadow transition peer-checked:left-[22px]')
      end
    end

    private

    def input_attributes
      {
        type:    'checkbox',
        **(@name ? { name: @name, value: @value } : {}),
        checked: @checked,
        class:   'sr-only peer',
        aria:    { label: @aria_label },
        data:    @data
      }
    end
  end
end
