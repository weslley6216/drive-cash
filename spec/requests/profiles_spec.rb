require 'rails_helper'

RSpec.describe 'Profiles', type: :request do
  let(:user) { create(:user, name: 'Weslley Souza', email_address: 'weslley@gmail.com', phone: '(11) 98765-4321') }

  describe 'GET /profile/edit' do
    it 'redirects to login when unauthenticated' do
      get edit_profile_path

      expect(response).to redirect_to(new_session_path)
    end

    context 'when authenticated' do
      before { login_as(user) }

      it 'renders the profile form with the current name and phone' do
        get edit_profile_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Weslley Souza')
        expect(response.body).to include('(11) 98765-4321')
      end

      it 'locks email and password behind a reauthentication prompt when the session is not elevated' do
        get edit_profile_path

        expect(response.body).to include(I18n.t('profiles.edit_view.email_locked'))
        expect(response.body).to include(I18n.t('profiles.edit_view.password_locked'))
        expect(response.body).to include('href="/reauthentication/new"')
        expect(response.body).not_to include('name="user[email_address]"')
        expect(response.body).not_to include('name="user[password]"')
      end

      it 'renders editable email and password fields when the session is elevated' do
        user.sessions.last.reauthenticate!

        get edit_profile_path

        expect(response.body).to include('name="user[email_address]"')
        expect(response.body).to include('name="user[password]"')
        expect(response.body).to include('name="user[password_confirmation]"')
      end

      it 'renders each editable field with its persisted value as data-saved-value' do
        user.sessions.last.reauthenticate!

        get edit_profile_path

        page = Capybara.string(response.body)
        expect(page).to have_css('input[name="user[name]"][data-saved-value="Weslley Souza"]')
        expect(page).to have_css('input[name="user[email_address]"][data-saved-value="weslley@gmail.com"]')
        expect(page).to have_css('input[name="user[phone]"][data-saved-value="(11) 98765-4321"]')
        expect(page).to have_css('input[name="user[password]"][data-saved-value=""]')
        expect(page).to have_css('input[name="user[password_confirmation]"][data-saved-value=""]')
      end

      it 'puts the photo input and the pending removal flag in the multipart profile form' do
        get edit_profile_path

        page = Capybara.string(response.body)
        expect(page).to have_css('form#profile-form[enctype="multipart/form-data"]')
        expect(page).to have_css('input[type="file"][name="user[avatar]"][form="profile-form"][data-saved-value=""]', visible: :all)
        expect(page).to have_css('input[type="hidden"][name="user[remove_avatar]"][form="profile-form"][value=""][data-saved-value=""]', visible: :all)
        expect(page).to have_css('[data-controller="avatar-crop avatar-draft"][data-avatar-draft-invalid-type-value="Foto deve ser JPG, PNG ou WebP"][data-avatar-draft-discard-label-value="Descartar prévia"][data-avatar-draft-remove-label-value="Remover foto"]')
        expect(page).to have_no_css('#avatar-form', visible: :all)
      end
    end

    context 'when the account is managed by Google' do
      let(:google_user) { create(:user, provider: 'google_oauth2', uid: 'uid-1', email_address: 'g@gmail.com') }

      before { login_as(google_user) }

      it 'shows the email as read-only managed by Google and hides the password section' do
        get edit_profile_path

        expect(response.body).to include(I18n.t('profiles.edit_view.email_managed'))
        expect(response.body).to include('g@gmail.com')
        expect(response.body).not_to include('name="user[email_address]"')
        expect(response.body).not_to include('name="user[password]"')
        expect(response.body).not_to include('href="/reauthentication/new"')
        expect(response.body).not_to include(I18n.t('profiles.edit_view.password_locked'))
      end

      it 'updates the name but ignores forged email and password changes' do
        patch profile_path, params: { user: { name: 'Novo', email_address: 'hacker@gmail.com', password: 'newpassword123', password_confirmation: 'newpassword123' } }

        expect(response).to redirect_to(edit_profile_path)
        expect(google_user.reload.name).to eq('Novo')
        expect(google_user.email_address).to eq('g@gmail.com')
        expect(google_user.authenticate('newpassword123')).to be(false)
      end
    end
  end

  describe 'PATCH /profile' do
    before { login_as(user) }

    it 'updates name and phone without elevation and renders the save button as saved' do
      patch profile_path, params: { user: { name: 'Novo Nome', phone: '(21) 90000-0000' } }

      expect(response).to redirect_to(edit_profile_path)
      follow_redirect!
      page = Capybara.string(response.body)
      expect(page).to have_button(I18n.t('profiles.edit_view.saved'))
      expect(page).to have_no_button(I18n.t('profiles.edit_view.save'))
      expect(page).to have_no_css('#flash [data-controller="flash"]')
      expect(user.reload.name).to eq('Novo Nome')
      expect(user.phone).to eq('(21) 90000-0000')
    end

    it 'does not render Salvo! when the submitted data equals the saved data' do
      patch profile_path, params: { user: { name: 'Weslley Souza', phone: '(11) 98765-4321' } }

      expect(response).to redirect_to(edit_profile_path)
      follow_redirect!
      page = Capybara.string(response.body)
      expect(page).to have_button(I18n.t('profiles.edit_view.save'))
      expect(page).to have_no_button(I18n.t('profiles.edit_view.saved'))
    end

    it 'does not render Salvo! when a blank phone is submitted for a user without phone' do
      user.update!(phone: nil)

      patch profile_path, params: { user: { name: 'Weslley Souza', phone: '' } }

      follow_redirect!
      page = Capybara.string(response.body)
      expect(page).to have_no_button(I18n.t('profiles.edit_view.saved'))
      expect(user.reload.phone).to be_nil
    end

    it 'renders the saving button disabled so it cannot submit the form a second time' do
      get edit_profile_path

      page = Capybara.string(response.body)
      expect(page).to have_button(I18n.t('profiles.edit_view.saving'), disabled: true, visible: :all)
      expect(page).to have_button(I18n.t('profiles.edit_view.save'), disabled: false)
    end

    it 'returns to the idle save button on the next visit after saving' do
      patch profile_path, params: { user: { name: 'Novo Nome' } }
      follow_redirect!

      get edit_profile_path

      page = Capybara.string(response.body)
      expect(page).to have_button(I18n.t('profiles.edit_view.save'))
      expect(page).to have_no_button(I18n.t('profiles.edit_view.saved'))
    end

    it 're-renders with 422 when the name is blank' do
      patch profile_path, params: { user: { name: '' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.name).to eq('Weslley Souza')
    end

    it 'keeps the persisted name as data-saved-value when the blank name is re-rendered with 422' do
      patch profile_path, params: { user: { name: '' } }

      page = Capybara.string(response.body)
      expect(page).to have_field('user[name]', with: '')
      expect(page).to have_css('input[name="user[name]"][data-saved-value="Weslley Souza"]')
    end

    it 'redirects to the reauthentication challenge when changing the email without an elevated session' do
      patch profile_path, params: { user: { email_address: 'novo@gmail.com' } }

      expect(response).to redirect_to(new_reauthentication_path)
      expect(user.reload.email_address).to eq('weslley@gmail.com')
    end

    it 'redirects to the reauthentication challenge when changing the password without an elevated session' do
      patch profile_path, params: { user: { password: 'newpassword123', password_confirmation: 'newpassword123' } }

      expect(response).to redirect_to(new_reauthentication_path)
      expect(user.reload.authenticate('newpassword123')).to be(false)
    end

    context 'with an elevated session' do
      before { user.sessions.last.reauthenticate! }

      it 'changes the email' do
        patch profile_path, params: { user: { email_address: 'novo@gmail.com' } }

        expect(response).to redirect_to(edit_profile_path)
        expect(user.reload.email_address).to eq('novo@gmail.com')
      end

      it 'changes the password' do
        patch profile_path, params: { user: { password: 'newpassword123', password_confirmation: 'newpassword123' } }

        expect(response).to redirect_to(edit_profile_path)
        expect(user.reload.authenticate('newpassword123')).to eq(user)
      end

      it 'signs out the other sessions but keeps the current one when the password changes' do
        other = user.sessions.create!(user_agent: 'other', ip_address: '9.9.9.9')

        patch profile_path, params: { user: { password: 'newpassword123', password_confirmation: 'newpassword123' } }

        expect(Session.exists?(other.id)).to be(false)
        expect(user.sessions.reload.count).to eq(1)
      end

      it 'keeps the other sessions when only the email changes' do
        other = user.sessions.create!(user_agent: 'other', ip_address: '9.9.9.9')

        patch profile_path, params: { user: { email_address: 'novo@gmail.com' } }

        expect(Session.exists?(other.id)).to be(true)
      end

      it 're-renders with 422 when the new password is too short' do
        patch profile_path, params: { user: { password: 'short', password_confirmation: 'short' } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(user.reload.authenticate('password123')).to eq(user)
      end
    end
  end
end
