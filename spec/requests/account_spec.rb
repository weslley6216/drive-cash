require 'rails_helper'

RSpec.describe 'Account', type: :request do
  let(:user) { create(:user, name: 'Weslley Souza', email_address: 'weslley@gmail.com') }

  describe 'GET /account' do
    it 'redirects to login when unauthenticated' do
      get account_path

      expect(response).to redirect_to(new_session_path)
    end

    context 'when authenticated' do
      before { login_as(user) }

      it 'renders the account view' do
        get account_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(I18n.t('account.show_view.heading'))
      end

      it 'renders the avatar with the first letter of the user name' do
        get account_path

        expect(response.body).to match(/<div[^>]+rounded-full[^>]+bg-blue-600[^>]*>\s*W\s*</)
      end

      it 'renders the account photo in the profile cards' do
        user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

        get account_path

        expect(response.body.scan(/<img[^>]+rounded-full object-cover/).size).to eq(3)
      end

      it 'renders the user name and email in the profile card' do
        get account_path

        expect(response.body).to include('Weslley Souza')
        expect(response.body).to include('weslley@gmail.com')
      end

      it 'joins email and phone with a middot in the desktop profile card' do
        user.update!(phone: '(11) 98765-4321')

        get account_path

        expect(response.body).to include('weslley@gmail.com · (11) 98765-4321')
      end

      it 'shows only the email when the user has no phone' do
        user.update!(phone: nil)

        get account_path

        expect(response.body).to include('weslley@gmail.com')
        expect(response.body).not_to include('weslley@gmail.com ·')
      end

      it 'renders both account groups with their items' do
        get account_path

        expect(response.body).to include(I18n.t('account.groups.account'))
        expect(response.body).to include(I18n.t('account.groups.preferences'))
        expect(response.body).to include(I18n.t('account.items.personal_data.label'))
        expect(response.body).to include(I18n.t('account.items.plan.label'))
        expect(response.body).to include(I18n.t('account.items.notifications.label'))
        expect(response.body).to include(I18n.t('account.items.vehicle.label'))
        expect(response.body).to include(I18n.t('account.items.exports.label'))
        expect(response.body).to include(I18n.t('account.items.help.label'))
      end

      it 'links the plan item to the plan screen' do
        get account_path

        expect(response.body).to include('href="/plan"')
      end

      it 'badges the plan item with the free plan name' do
        get account_path

        expect(response.body).to include(I18n.t('plans.names.free'))
        expect(response.body).to include(I18n.t('account.items.plan.sub', plan: I18n.t('plans.names.free')))
      end

      it 'badges the plan item with the pro plan name for a subscriber' do
        user.update!(plan: :pro, plan_billing: :yearly, plan_since: Time.zone.local(2026, 3, 3))

        get account_path

        expect(response.body).to include(I18n.t('account.items.plan.sub', plan: I18n.t('plans.names.pro')))
      end

      it 'invites a free user to know the pro plan' do
        get account_path

        expect(response.body).to include(I18n.t('account.show_view.know_pro'))
      end

      it 'hides the pro invitation from a subscriber' do
        user.update!(plan: :pro, plan_billing: :yearly, plan_since: Time.zone.local(2026, 3, 3))

        get account_path

        expect(response.body).not_to include(I18n.t('account.show_view.know_pro'))
      end

      it 'renders the vehicle summary with model, year and odometer when the user has a vehicle' do
        create(:vehicle, user: user, vehicle_model: 'Onix', year: 2021, odometer_km: 48_412)

        get account_path

        expect(response.body).to include('Onix 2021 · 48.412 km')
      end

      it 'falls back to the generic vehicle subtitle when the user has no vehicle' do
        get account_path

        expect(response.body).to include(I18n.t('account.items.vehicle.sub'))
      end

      it 'renders the export item label and subtitle from the account locale' do
        get account_path

        expect(response.body).to include(I18n.t('account.items.exports.label'))
        expect(response.body).to include(I18n.t('account.items.exports.sub'))
      end

      it 'links personal data to the edit profile screen and help to the help center' do
        get account_path

        expect(response.body).to include('href="/vehicle"')
        expect(response.body).to include('href="/profile/edit"')
        expect(response.body).to include('href="/help"')
      end

      it 'links notifications to the notification center' do
        get account_path

        expect(response.body).to include('href="/notifications"')
      end

      it 'lists the Avisos item linking to the preferences' do
        get account_path

        expect(response.body).to include(I18n.t('account.items.notification_preferences.label'))
        expect(response.body).to include('href="/notification_preferences/edit?return_to=%2Faccount"')
      end

      it 'renders the sign out button with red border' do
        get account_path

        expect(response.body).to include(I18n.t('account.show_view.sign_out_button'))
        expect(response.body).to include('border-red-200')
        expect(response.body).to include('text-red-600')
      end

      it 'wires the confirm-action stimulus controller on the sign out buttons' do
        get account_path

        expect(response.body.scan('data-controller="confirm-action"').size).to be >= 2
        expect(response.body.scan('data-action="click->confirm-action#open"').size).to be >= 2
      end

      it 'renders logout confirmation overlays hidden by default' do
        get account_path

        expect(response.body.scan('data-confirm-action-target="overlay"').size).to be >= 2
      end

      it 'renders the desktop session block with sign out short label' do
        get account_path

        expect(response.body).to include(I18n.t('account.show_view.session_description'))
        expect(response.body).to include(I18n.t('account.show_view.sign_out_short'))
      end

      it 'renders the desktop edit profile link and the know-PRO button' do
        get account_path

        expect(response.body).to include(I18n.t('account.show_view.edit_profile'))
        expect(response.body).to include(I18n.t('account.show_view.know_pro'))
      end

      it 'makes the mobile profile card a link to the edit profile screen' do
        get account_path

        expect(response.body).to match(%r{<a[^>]+href="/profile/edit"[^>]*>.*?#{I18n.t('account.show_view.edit_profile_hint')}}m)
      end

      it 'renders the version footer' do
        get account_path

        expect(response.body).to match(/DriveCash · versão/)
      end

      it 'renders the desktop sidebar' do
        get account_path

        expect(response.body).to include('lg:flex lg:flex-col lg:w-60')
      end

      it 'submits the logout via a DELETE /session form' do
        get account_path

        expect(response.body).to include('action="/session"')
        expect(response.body).to include('name="_method" value="delete"')
      end
    end
  end
end
