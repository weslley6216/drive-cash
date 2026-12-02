require 'rails_helper'

RSpec.describe 'Plans', type: :request do
  let(:user) { create(:user) }

  describe 'GET /plan' do
    it 'redirects to login when unauthenticated' do
      get plan_path

      expect(response).to redirect_to(new_session_path)
    end

    context 'when the user is free' do
      before { login_as(user) }

      it 'renders the sales screen comparing both plans' do
        get plan_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(I18n.t('plans.show_view.heading'))
        expect(response.body).to include(I18n.t('plans.show_view.current_plan'))
        expect(response.body).to include(I18n.t('plans.free_card.forever'))
        expect(response.body).to include(I18n.t('plans.pro_card.recommended'))
      end

      it 'shows how many Caju messages the free user spent this month with a proportional amber bar' do
        create(:caju_usage, user: user, messages_count: 7)

        get plan_path

        expect(response.body).to include('Caju: 7 de 10 mensagens usadas este mês')
        expect(response.body).to include('style="width: 70%"')
      end

      it 'starts the Caju bar empty when the free user sent no message this month' do
        get plan_path

        expect(response.body).to include('Caju: 0 de 10 mensagens usadas este mês')
        expect(response.body).to include('style="width: 0%"')
      end

      it 'renders both billing prices so the toggle works client-side' do
        get plan_path

        expect(response.body).to include("R$\u00A011,92")
        expect(response.body).to include("R$\u00A014,90")
        expect(response.body).to include('data-controller="plan-billing"')
      end

      it 'hands the toggle classes to the stimulus controller' do
        get plan_path

        expect(response.body).to include(%(data-plan-billing-active-class="#{Plans::PriceToggleComponent::ACTIVE_CLASSES}"))
        expect(response.body).to include(%(data-plan-billing-idle-class="#{Plans::PriceToggleComponent::IDLE_CLASSES}"))
      end

      it 'advertises the yearly discount derived from the catalog' do
        get plan_path

        expect(response.body).to include('−20%')
      end

      it 'links the back button to the account hub' do
        get plan_path

        expect(response.body).to include('href="/account"')
      end

      it 'renders the desktop pitch alongside the mobile layout' do
        get plan_path

        expect(response.body).to include(I18n.t('plans.show_view.desktop_headline'))
        expect(response.body).to include(I18n.t('plans.show_view.mobile_subtitle'))
      end
    end

    context 'when the user is pro' do
      let(:user) { create(:user, :pro) }

      before { login_as(user) }

      it 'renders the active subscription instead of the sales pitch' do
        get plan_path

        expect(response.body).to include(I18n.t('plans.subscription_view.brand'))
        expect(response.body).to include(I18n.t('plans.subscription_view.active_badge'))
        expect(response.body).not_to include(I18n.t('plans.pro_card.cta'))
      end

      context 'with a yearly subscription started in March' do
        let(:user) { create(:user, :pro, plan_since: Time.zone.local(2026, 3, 3)) }

        it 'states the billing period and the next charge date' do
          travel_to Date.new(2026, 7, 16) do
            get plan_path

            expect(response.body).to include(I18n.t('plans.subscription_view.billing_line.yearly', price: "R$\u00A0143,00"))
            expect(response.body).to include(I18n.t('plans.subscription_view.next_charge', date: '03 de março de 2027'))
          end
        end
      end

      context 'with a monthly subscription started in March' do
        let(:user) { create(:user, :pro, plan_billing: :monthly, plan_since: Time.zone.local(2026, 3, 3)) }

        it 'states the billing period and the next charge date' do
          travel_to Date.new(2026, 7, 16) do
            get plan_path

            expect(response.body).to include(I18n.t('plans.subscription_view.billing_line.monthly', price: "R$\u00A014,90"))
            expect(response.body).to include(I18n.t('plans.subscription_view.next_charge', date: '03 de agosto de 2026'))
          end
        end
      end

      it 'offers subscription management' do
        get plan_path

        expect(response.body).to include(I18n.t('plans.subscription_view.manage'))
        expect(response.body).to include(I18n.t('plans.subscription_view.payment_history'))
      end

      it 'lists the active benefits' do
        get plan_path

        expect(response.body).to include(I18n.t('plans.subscription_view.benefits_title'))
        expect(response.body).to include(I18n.t('plans.features.backup'))
      end
    end
  end

  describe 'PATCH /plan' do
    before { login_as(user) }

    it 'answers the subscribe cta with an honest checkout notice' do
      patch plan_path

      expect(response).to redirect_to(plan_path)
      follow_redirect!
      expect(response.body).to include(I18n.t('plans.flash.checkout_soon'))
    end

    it 'does not upgrade the user without a real payment' do
      patch plan_path

      expect(user.reload).to be_free
    end
  end
end
