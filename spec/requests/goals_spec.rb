require 'rails_helper'

RSpec.describe 'Goals', type: :request do
  let(:current_user) { create(:user) }

  before { login_as(current_user) }

  describe 'GET /goals' do
    it 'renders successfully with bottom nav, empty CTA and empty state when the user has no goals' do
      get goals_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include('href="/goals"')
      expect(response.body).to include('text-blue-600')
      expect(response.body).to include(I18n.t('goals.index.new_goal'))
      expect(response.body).to include(I18n.t('empty_states.goals.title'))
      expect(response.body).to include(I18n.t('empty_states.goals.cta'))
    end

    it 'renders the goal card when a goal exists' do
      create(:goal, user: current_user)

      get goals_path

      expect(response.body).not_to include(I18n.t('empty_states.goals.title'))
    end

    it 'renders monthly hero when a monthly goal exists' do
      create(:goal,
             user:          current_user,
             kind:          'monthly',
             target_amount: 6000,
             period_start:  Date.current.beginning_of_month,
             period_end:    Date.current.end_of_month)
      create(:earning, user: current_user, date: Date.current, amount: 1500)

      get goals_path

      expect(response.body).to include(I18n.t('goals.index.monthly.label'))
      expect(response.body).to include("R$\u00A01.500,00")
    end

    it 'uses Date.current as reference so days_remaining reflects today, not end of month' do
      travel_to Date.new(2026, 6, 15) do
        create(:goal, user: current_user, kind: 'monthly', target_amount: 6000,
               period_start: Date.new(2026, 6, 1), period_end: Date.new(2026, 6, 30))

        get goals_path

        expect(response.body).to include(I18n.t('goals.index.monthly.days_left', count: 16))
      end
    end

    it 'renders past monthly goals when they exist' do
      travel_to Date.new(2026, 6, 15) do
        create(:goal, user: current_user, kind: 'monthly', target_amount: 5000,
               period_start: Date.new(2026, 4, 1), period_end: Date.new(2026, 4, 30))
        create(:earning, user: current_user, date: Date.new(2026, 4, 15), amount: 6000)

        get goals_path

        expect(response.body).to include(I18n.t('goals.index.past_goals.title'))
        expect(response.body).to include(I18n.t('goals.index.past_goals.achieved_yes'))
      end
    end

    it 'renders the subtitle with the selected month and year' do
      travel_to Date.new(2026, 6, 15) do
        get goals_path, params: { year: 2026, month: 4 }

        expect(response).to have_http_status(:success)
        expect(response.body).to include(I18n.t('goals.index.subtitle', month_name: 'Abril', year: 2026))
      end
    end

    it 'suggests a realistic target from the last three closed months when the user has no goals' do
      travel_to Date.new(2026, 11, 14) do
        create(:earning, user: current_user, date: Date.new(2026, 8, 10), amount: 6000)
        create(:earning, user: current_user, date: Date.new(2026, 9, 10), amount: 6300)
        create(:earning, user: current_user, date: Date.new(2026, 10, 10), amount: 6441)

        get goals_path

        expect(response.body).to include(I18n.t('goals.index.suggestion.label'))
        expect(response.body).to include("R$\u00A06.200,00")
      end
    end
  end

  describe 'GET /goals/new' do
    it 'renders the modal form' do
      get new_goal_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include('turbo-frame')
      expect(response.body).to include(I18n.t('goals.index.form.title_new'))
    end

    it 'renders the money placeholder from the form_fields fallback' do
      get new_goal_path

      expect(response.body).to include('placeholder="R$ 0,00"')
      expect(response.body).not_to include('translation missing')
    end

    it 'renders kind and metric selects without a blank option and with defaults selected' do
      get new_goal_path

      expect(response.body).not_to include('<option value="" label=" "></option>')
      expect(response.body).to include('selected="selected" value="monthly"')
      expect(response.body).to include('selected="selected" value="profit"')
    end
  end

  describe 'POST /goals' do
    let(:valid_params) do
      {
        goal: {
          kind:          'monthly',
          target_amount: '6000.00',
          period_start:  Date.current.beginning_of_month.to_s,
          period_end:    Date.current.end_of_month.to_s,
          metric:        'profit'
        }
      }
    end

    it 'creates a goal and responds with modal clear and turbo_stream refresh' do
      post goals_path, params: valid_params, as: :turbo_stream

      expect(Goal.count).to eq(1)
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq(Mime[:turbo_stream])
      expect(response.body).to include('action="update"').and include('action="refresh"')
    end

    it 'still redirects to /goals for non-turbo (html) submissions' do
      post goals_path, params: valid_params

      expect(response).to redirect_to(goals_path)
    end

    it 'rerenders the form with errors on invalid params' do
      post goals_path, params: { goal: { kind: 'monthly', target_amount: '0' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('goals.index.form.title_new'))
    end
  end

  describe 'GET /goals/:id/edit' do
    let(:goal) do
      create(:goal,
             user:          current_user,
             kind:          'monthly',
             target_amount: 5000,
             period_start:  Date.current.beginning_of_month,
             period_end:    Date.current.end_of_month)
    end

    it 'renders the edit modal form' do
      get edit_goal_path(goal)

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('goals.index.form.title_edit'))
    end

    context 'when the goal has ended' do
      let(:ended_goal) do
        create(:goal,
               user:          current_user,
               kind:          'monthly',
               target_amount: 5000,
               period_start:  Date.current.prev_month.beginning_of_month,
               period_end:    Date.current.prev_month.end_of_month)
      end

      it 'redirects to goals and does not render the edit modal' do
        get edit_goal_path(ended_goal)

        expect(response).to redirect_to(goals_path)
        expect(flash[:alert]).to eq(I18n.t('goals.index.locked_not_editable'))
      end
    end

    context 'when the running goal is already reached' do
      before { create(:earning, user: current_user, amount: 5000, date: Date.current) }

      it 'redirects to goals and does not render the edit modal' do
        get edit_goal_path(goal)

        expect(response).to redirect_to(goals_path)
        expect(flash[:alert]).to eq(I18n.t('goals.index.locked_not_editable'))
      end
    end

    context 'when the running goal was hit and slipped back below the target' do
      before do
        create(:earning, user: current_user, amount: 5000, date: Date.current.beginning_of_month)
        create(:expense, user: current_user, amount: 10, date: Date.current.end_of_month, paid: true)
      end

      it 'redirects to goals and does not render the edit modal' do
        get edit_goal_path(goal)

        expect(response).to redirect_to(goals_path)
        expect(flash[:alert]).to eq(I18n.t('goals.index.locked_not_editable'))
      end
    end
  end

  describe 'PATCH /goals/:id' do
    let(:goal) do
      create(:goal,
             user:          current_user,
             kind:          'monthly',
             target_amount: 5000,
             period_start:  Date.current.beginning_of_month,
             period_end:    Date.current.end_of_month)
    end

    it 'updates the goal and responds with modal clear and turbo_stream refresh' do
      patch goal_path(goal), params: { goal: { target_amount: '9000.00' } }, as: :turbo_stream

      expect(goal.reload.target_amount).to eq(9000)
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq(Mime[:turbo_stream])
      expect(response.body).to include('action="update"').and include('action="refresh"')
    end

    it 'still redirects to /goals for non-turbo (html) updates' do
      patch goal_path(goal), params: { goal: { target_amount: '9000.00' } }

      expect(goal.reload.target_amount).to eq(9000)
      expect(response).to redirect_to(goals_path)
    end

    it 'rerenders the edit form with errors on invalid params' do
      patch goal_path(goal), params: { goal: { target_amount: '0' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t('goals.index.form.title_edit'))
    end

    context 'when the goal has ended' do
      let(:ended_goal) do
        create(:goal,
               user:          current_user,
               kind:          'monthly',
               target_amount: 5000,
               period_start:  Date.current.prev_month.beginning_of_month,
               period_end:    Date.current.prev_month.end_of_month)
      end

      it 'rejects the turbo update without persisting' do
        patch goal_path(ended_goal), params: { goal: { target_amount: '9000.00' } }, as: :turbo_stream

        expect(response.body).to include('action="update"').and include('action="refresh"')
        expect(ended_goal.reload.target_amount).to eq(5000)
        expect(flash[:alert]).to eq(I18n.t('goals.index.locked_not_editable'))
      end

      it 'redirects the html update without persisting' do
        patch goal_path(ended_goal), params: { goal: { target_amount: '9000.00' } }

        expect(response).to redirect_to(goals_path)
        expect(ended_goal.reload.target_amount).to eq(5000)
      end
    end
  end

  describe 'DELETE /goals/:id' do
    let(:goal) do
      create(:goal,
             user:          current_user,
             kind:          'monthly',
             target_amount: 5000,
             period_start:  Date.current.beginning_of_month,
             period_end:    Date.current.end_of_month)
    end

    before { goal }

    it 'destroys the goal and redirects' do
      expect {
        delete goal_path(goal)
      }.to change(Goal, :count).by(-1)

      expect(response).to redirect_to(goals_path)
    end

    it 'scopes find to current user (404 for other users goals)' do
      other_user = create(:user)
      other_goal = create(:goal, user:         other_user,
                                 kind:         'weekly',
                                 period_start: Date.current.beginning_of_week,
                                 period_end:   Date.current.end_of_week)

      delete goal_path(other_goal)

      expect(response).to have_http_status(:not_found)
    end
  end
end
