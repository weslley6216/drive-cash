require 'rails_helper'

RSpec.describe 'Profiles::Avatars', type: :request do
  let(:user) { create(:user) }

  describe 'PATCH /profile/avatar' do
    it 'redirects to login when unauthenticated' do
      patch profile_avatar_path, params: { user: { avatar: fixture_file_upload('avatar.png', 'image/png') } }

      expect(response).to redirect_to(new_session_path)
    end

    context 'when authenticated' do
      before { login_as(user) }

      it 'attaches the photo and redirects back to the profile' do
        patch profile_avatar_path, params: { user: { avatar: fixture_file_upload('avatar.png', 'image/png') } }

        expect(response).to redirect_to(edit_profile_path)
        expect(user.reload.avatar).to be_attached
        expect(user.avatar.blob.content_type).to eq('image/png')
      end

      it 'refuses a file that is not a photo and keeps the previous one' do
        user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'previous.png', content_type: 'image/png')
        upload = Rack::Test::UploadedFile.new(StringIO.new('plain text'), 'text/plain', original_filename: 'notes.txt')

        patch profile_avatar_path, params: { user: { avatar: upload } }

        expect(response).to redirect_to(edit_profile_path)
        expect(flash[:alert]).to eq('Foto deve ser JPG, PNG ou WebP')
        expect(user.reload.avatar.filename.to_s).to eq('previous.png')
      end

      it 'refuses a photo above the size limit' do
        oversized = file_fixture('avatar.png').binread + ('0' * User::MAX_AVATAR_BYTES)
        upload = Rack::Test::UploadedFile.new(StringIO.new(oversized), 'image/png', original_filename: 'big.png')

        patch profile_avatar_path, params: { user: { avatar: upload } }

        expect(flash[:alert]).to eq('Foto deve ter no máximo 1 MB')
        expect(user.reload.avatar).not_to be_attached
      end
    end
  end

  describe 'DELETE /profile/avatar' do
    it 'redirects to login when unauthenticated' do
      delete profile_avatar_path

      expect(response).to redirect_to(new_session_path)
    end

    context 'when authenticated' do
      before { login_as(user) }

      it 'purges the photo and redirects back to the profile with the removed toast' do
        user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

        expect { perform_enqueued_jobs { delete profile_avatar_path } }.to change(ActiveStorage::Blob, :count).by(-1)
        expect(response).to redirect_to(edit_profile_path)
        expect(flash[:pill]).to eq('Foto removida')
        expect(user.reload.avatar).not_to be_attached
      end

      it 'redirects back to the profile when there is no photo to remove' do
        delete profile_avatar_path

        expect(response).to redirect_to(edit_profile_path)
        expect(flash[:pill]).to eq('Foto removida')
      end
    end
  end
end
