module Goals
  class GoalBadgeComponent < ApplicationComponent
    SIZES = {
      compact: { box: 'px-2.5 py-1.5 gap-1.5', icon: 'w-3 h-3', text: 'text-xs' },
      wide:    { box: 'px-3 py-2 gap-2', icon: 'w-3.5 h-3.5', text: 'text-sm' }
    }.freeze

    def initialize(text:, colors:, size:, spacing:, icon: nil)
      @text = text
      @colors = colors
      @size = size
      @spacing = spacing
      @icon = icon
    end

    def view_template
      dimensions = SIZES.fetch(@size)

      div(class: "#{@spacing} #{dimensions[:box]} border rounded-lg inline-flex items-center #{@colors}") do
        render @icon.new(class: dimensions[:icon], 'stroke-width': '2.5') if @icon
        span(class: "#{dimensions[:text]} font-medium") { @text }
      end
    end
  end
end
