require 'rails_helper'

RSpec.describe Goals::AnnualBarComponent, type: :component do
  let(:goal) do
    build_stubbed(:goal, kind:         'annual',
                         period_start: Date.new(2026, 1, 1),
                         period_end:   Date.new(2026, 12, 31))
  end
  let(:progress) do
    { goal: goal, current: 20_000, target: 80_000, percent: 25, days_remaining: 199 }
  end
  let(:html) { view_context.render(described_class.new(progress: progress)) }

  it 'renders a horizontal bar with width matching percent' do
    expect(html).to include('width: 25%')
  end

  it 'shows current and target formatted in BRL' do
    expect(html).to include("R$\u00A020.000,00")
    expect(html).to include("R$\u00A080.000,00")
  end

  it 'shows remaining months derived from days_remaining' do
    expected_months = (199 / 30.0).round
    expect(html).to include(I18n.t('goals.index.annual.remaining_months', count: expected_months))
  end

  it 'shows the months left phrase on a phone' do
    expect(html).to include(I18n.t('goals.index.annual.months_left', count: 7))
  end

  it 'shows the percentage with a decimal comma in purple' do
    expect(html).to include('text-purple-700')
    expect(html).to include('25,0%')
  end

  context 'when the goal is a hair short of the target' do
    let(:progress) do
      { goal: goal, current: 79_970, target: 80_000, percent: 99.9625, days_remaining: 199 }
    end

    it 'rounds the percentage down so it never reads 100' do
      expect(html).to include('99,9%')
    end

    it 'keeps the bar width short of full' do
      expect(html).to include('width: 99%')
    end
  end

  it 'keeps the percent line and no badge while the goal is running' do
    expect(html).to include('25,0%')
    expect(html).not_to include('bg-emerald-50')
  end

  it 'names the metric and year on a phone and calls it the annual goal on a desktop' do
    expect(html).to include(I18n.t('goals.index.annual.metric_year', metric: 'Lucro', year: 2026))
    expect(html).to include(I18n.t('goals.index.annual.label_desktop'))
  end

  it 'renders gradient bar from purple-400 to purple-600' do
    expect(html).to include('from-purple-400')
    expect(html).to include('to-purple-600')
  end

  it 'clamps the bar width when percent exceeds 100' do
    output = view_context.render(described_class.new(progress: progress.merge(percent: 120)))

    expect(output).to include('width: 100%')
  end

  it 'renders an edit link to edit_goal_path inside a modal frame' do
    expect(html).to include("href=\"#{view_context.edit_goal_path(progress[:goal])}\"")
    expect(html).to include('turbo-frame="modal"')
  end

  it 'hides the edit link when the annual goal is locked' do
    output = view_context.render(described_class.new(progress: progress.merge(locked: true)))

    expect(output).not_to include("href=\"#{view_context.edit_goal_path(goal)}\"")
    expect(output).not_to include('turbo-frame="modal"')
  end

  context 'when the year goal is reached' do
    let(:running_goal) do
      build_stubbed(:goal, kind:         'annual',
                           period_start: Date.current.beginning_of_year,
                           period_end:   Date.current.end_of_year)
    end
    let(:reached_progress) do
      progress.merge(goal: running_goal, current: 75_440.60, target: 75_000, percent: 100.587,
                     reached: true, locked: true, surplus: 440.60, days_remaining: 24)
    end
    let(:reached_html) { view_context.render(described_class.new(progress: reached_progress)) }

    it 'swaps the percent line for the emerald reached badge with the surplus on phone and desktop' do
      reached = I18n.t('goals.index.monthly.reached', surplus: "R$ 440,60")

      expect(reached_html.scan(reached).size).to eq(2)
      expect(reached_html).to include('bg-emerald-50 border-emerald-200 text-emerald-700')
    end

    it 'uses the compact badge right below the bar' do
      expect(reached_html).to include('mt-1 px-2.5 py-1.5 gap-1.5')
      expect(reached_html).to include('w-3 h-3')
    end

    it 'drops the percent and the months left phrases' do
      expect(reached_html).not_to include('100,6%')
      expect(reached_html).not_to include(I18n.t('goals.index.annual.months_left', count: 1))
      expect(reached_html).not_to include(I18n.t('goals.index.annual.remaining_months', count: 1))
    end

    it 'keeps the bar full and purple with room below it on the desktop' do
      expect(reached_html).to include('width: 100%')
      expect(reached_html).to include('from-purple-400')
      expect(reached_html).to include('h-2 bg-slate-100 rounded-full overflow-hidden mt-3 mb-3')
    end

    it 'swaps the pencil for a link from the whole card to the goal outcome' do
      outcome_path = view_context.goal_outcome_path(running_goal, running_goal.period_start, return_to: '/')

      expect(reached_html.scan('<a ').size).to eq(1)
      expect(reached_html).to include(%(hover:bg-slate-50" href="#{ERB::Util.html_escape(outcome_path)}">))
    end
  end
end
