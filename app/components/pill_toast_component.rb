class PillToastComponent < ApplicationComponent
  def initialize(payload:)
    @payload = payload
  end

  def view_template
    div(
      class: 'fixed left-0 right-0 top-[132px] z-50 flex justify-center pointer-events-none lg:left-60 lg:top-[237px]',
      role:  'status',
      data:  { controller: 'flash' }
    ) do
      div(class: 'flex items-center gap-2 bg-slate-900 text-white text-xs font-medium px-3.5 py-2 rounded-2xl shadow-lg') do
        render PhlexIcons::Lucide::Check.new(class: 'w-[13px] h-[13px] text-emerald-400', 'stroke-width': '2.6')
        plain @payload
      end
    end
  end
end
