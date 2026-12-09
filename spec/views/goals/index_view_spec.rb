require 'rails_helper'

RSpec.describe Goals::IndexView, type: :component do
  let(:user) { create(:user) }
  let(:filters) { { year: 2026, month: 6 } }

  before do
    allow(Current).to receive(:user).and_return(user)
  end

  context 'when user has no goals' do
    let(:progress) { { weekly: nil, monthly: nil, annual: nil, achievements: [] } }
    let(:html) { view_context.render(described_class.new(progress: progress, filters: filters, unread_count: 0)) }

    it 'renders the empty CTA' do
      expect(html).to include(I18n.t('empty_states.goals.title'))
      expect(html).to include('href="/goals/new"')
    end

    it 'omits the past goals section without past goals' do
      expect(html).not_to include(I18n.t('goals.index.past_goals.title'))
    end

    it 'offers a new goal from the header' do
      expect(html).to include(I18n.t('goals.index.new_goal'))
      expect(html).to include(%(aria-label="#{I18n.t('goals.index.new_goal_aria')}"))
    end

    it 'renders bottom nav with goals active' do
      expect(html).to include('href="/goals"')
      expect(html).to include('text-blue-600')
    end

    it 'omits the suggestion card without a suggestion' do
      expect(html).not_to include(I18n.t('goals.index.suggestion.label'))
    end

    it 'renders the suggestion card below the empty block' do
      output = view_context.render(described_class.new(progress: progress, filters: filters, suggestion: BigDecimal('6200'), unread_count: 0))

      expect(output).to include(I18n.t('goals.index.suggestion.label'))
      expect(output).to include("R$\u00A06.200,00")
      expect(output.index(I18n.t('empty_states.goals.title'))).to be < output.index(I18n.t('goals.index.suggestion.label'))
    end
  end

  context 'desktop layout when monthly goal exists' do
    let(:goal) do
      create(:goal, user: user, kind: 'monthly', target_amount: 6000,
                    period_start: Date.new(2026, 6, 1), period_end: Date.new(2026, 6, 30))
    end
    let(:progress) do
      {
        weekly:       nil,
        monthly:      {
          goal: goal, current: 1500, target: 6000, percent: 25,
          projection: 3000, on_track: false, remaining_per_day: 300, days_remaining: 15
        },
        annual:       nil,
        achievements: []
      }
    end
    let(:html) { view_context.render(described_class.new(progress: progress, filters: filters, unread_count: 0)) }

    it 'uses 12-column grid layout for cards' do
      expect(html).to include('grid-cols-12')
    end

    it 'renders the achievements row within the columns grid' do
      expect(html).to include(I18n.t('goals.index.achievements.title'))
    end

    it 'renders the wide 200px ring in the hero area' do
      expect(html).to include('width="200" height="200"')
    end

    it 'omits the suggestion card when a goal exists' do
      output = view_context.render(described_class.new(progress: progress, filters: filters, suggestion: BigDecimal('6200'), unread_count: 0))

      expect(output).not_to include(I18n.t('goals.index.suggestion.label'))
    end
  end

  context 'when weekly and annual goals exist' do
    let(:weekly_goal) do
      create(:goal, user: user, kind: 'weekly',
                    period_start: Date.current.beginning_of_week, period_end: Date.current.end_of_week)
    end
    let(:annual_goal) do
      create(:goal, user: user, kind: 'annual',
                    period_start: Date.current.beginning_of_year, period_end: Date.current.end_of_year)
    end
    let(:progress) do
      {
        weekly:       {
          goal: weekly_goal, current: 500, target: 1400, percent: 35,
          days: (weekly_goal.period_start..weekly_goal.period_end).map { |day|
            { date: day, value: 100, done: day < Date.current, today: day == Date.current }
          }
        },
        monthly:      nil,
        annual:       {
          goal: annual_goal, current: 20_000, target: 80_000, percent: 25,
          projection: 40_000, on_track: false, remaining_per_day: 200, days_remaining: 199
        },
        achievements: []
      }
    end
    let(:html) { view_context.render(described_class.new(progress: progress, filters: filters, unread_count: 0)) }

    it 'renders weekly label and percentage' do
      expect(html).to include(I18n.t('goals.index.weekly.label'))
      expect(html).to include('35,0%')
    end

    it 'renders the weekly period date range' do
      expect(html).to include("#{weekly_goal.period_start.day} a #{weekly_goal.period_end.day} de")
    end

    it 'renders the compact desktop period with rounded amounts' do
      start_day = weekly_goal.period_start.day
      end_label = I18n.l(weekly_goal.period_end, format: '%-d %B')
      expected = I18n.t('goals.index.weekly.desktop_summary', start: start_day, end: end_label, value: "R$\u00A0500", target: "R$\u00A01.400")

      expect(html).to include(expected)
    end

    it 'renders weekly progress amounts side by side' do
      expect(html).to include(I18n.t('goals.index.weekly.progress', value: "R$\u00A0500,00", target: "R$\u00A01.400,00"))
      expect(html).to include(I18n.t('goals.index.weekly.remaining', value: "R$\u00A0900,00"))
    end

    it 'renders annual bar section' do
      expect(html).to include('width: 25%')
    end

    it 'renders edit links for all visible goals' do
      expect(html).to include("href=\"#{view_context.edit_goal_path(weekly_goal)}\"")
    end
  end

  context 'when the weekly goal is reached' do
    let(:weekly_goal) do
      create(:goal, user: user, kind: 'weekly',
                    period_start: Date.current.beginning_of_week, period_end: Date.current.end_of_week)
    end
    let(:progress) do
      {
        weekly:       {
          goal: weekly_goal, current: 1500, target: 1400, percent: 107, reached: true, locked: true,
          days: (weekly_goal.period_start..weekly_goal.period_end).map { |day|
            { date: day, value: 100, done: day < Date.current, today: day == Date.current }
          }
        },
        monthly:      nil,
        annual:       nil,
        achievements: []
      }
    end
    let(:html) { view_context.render(described_class.new(progress: progress, filters: filters, unread_count: 0)) }

    it 'links the whole weekly card to the goal outcome' do
      expect(html).to include(%(<a class="block col-span-12 lg:col-span-5))
      expect(html).to include(%(hover:bg-slate-50" href="/goals/#{weekly_goal.id}/outcomes/#{weekly_goal.period_start}?return_to=%2F">))
    end
  end

  context 'when the weekly goal is locked' do
    let(:weekly_goal) do
      create(:goal, user: user, kind: 'weekly',
                    period_start: Date.current.beginning_of_week - 7, period_end: Date.current.end_of_week - 7)
    end
    let(:progress) do
      {
        weekly:       {
          goal: weekly_goal, current: 500, target: 1400, percent: 35, locked: true,
          days: (weekly_goal.period_start..weekly_goal.period_end).map { |day|
            { date: day, value: 100, done: true, today: false }
          }
        },
        monthly:      nil,
        annual:       nil,
        achievements: []
      }
    end
    let(:html) { view_context.render(described_class.new(progress: progress, filters: filters, unread_count: 0)) }

    it 'hides the weekly edit link' do
      expect(html).not_to include(view_context.edit_goal_path(weekly_goal))
    end
  end

  context 'when past monthly goals include a missed one' do
    let(:missed_goal) do
      create(:goal, user: user, kind: 'monthly', target_amount: 5000,
                    period_start: Date.new(2026, 5, 1), period_end: Date.new(2026, 5, 31))
    end
    let(:past_monthly) do
      [{ goal: missed_goal, current: 3000, target: 5000, percent: 60, reached: false }]
    end
    let(:progress) { { weekly: nil, monthly: nil, annual: nil, achievements: [] } }
    let(:html) do
      view_context.render(described_class.new(progress: progress, filters: filters, past_monthly: past_monthly, unread_count: 0))
    end

    it 'renders the missed chip with percentage' do
      expect(html).to include(I18n.t('goals.index.past_goals.title'))
      expect(html).to include(I18n.t('goals.index.past_goals.achieved_no', percent: 60))
    end

    it 'truncates the missed percentage in a bold amber chip' do
      rows = [{ goal: missed_goal, current: 3995, target: 5000, percent: 79.9, reached: false }]

      rendered = view_context.render(described_class.new(progress: progress, filters: filters, past_monthly: rows, unread_count: 0))

      expect(rendered).to include('font-semibold px-2 py-1 rounded-full tabular-nums text-amber-700 bg-amber-50">79%</span>')
    end

    it 'labels a hit past goal with a bold emerald chip' do
      rows = [{ goal: missed_goal, current: 5200, target: 5000, percent: 104, reached: true }]

      rendered = view_context.render(described_class.new(progress: progress, filters: filters, past_monthly: rows, unread_count: 0))

      expect(rendered).to include('font-semibold px-2 py-1 rounded-full tabular-nums text-emerald-700 bg-emerald-50">Batida</span>')
    end

    it 'links every past goal row to the outcome of its period' do
      hit_goal = create(:goal, user: user, kind: 'monthly', target_amount: 4000,
                               period_start: Date.new(2026, 4, 1), period_end: Date.new(2026, 4, 30))
      rows = past_monthly + [{ goal: hit_goal, current: 4200, target: 4000, percent: 105, reached: true }]

      rendered = view_context.render(described_class.new(progress: progress, filters: filters, past_monthly: rows, unread_count: 0))

      expect(rendered).to include(%(href="/goals/#{missed_goal.id}/outcomes/2026-05-01?return_to=%2F"))
      expect(rendered).to include(%(href="/goals/#{hit_goal.id}/outcomes/2026-04-01?return_to=%2F"))
    end
  end
end
