require 'rails_helper'

RSpec.describe User, type: :model do
  it 'is valid with valid attributes' do
    user = build(:user)

    expect(user).to be_valid
  end

  it 'is invalid without name' do
    user = build(:user, name: nil)

    expect(user).not_to be_valid
  end

  it 'is invalid without email_address' do
    user = build(:user, email_address: nil)

    expect(user).not_to be_valid
  end

  describe 'email domain validation' do
    it 'accepts emails from allowed providers' do
      User::ALLOWED_EMAIL_DOMAINS.each do |domain|
        user = build(:user, email_address: "driver@#{domain}")

        expect(user).to be_valid, "expected #{domain} to be allowed"
      end
    end

    it 'rejects emails from unknown domains' do
      user = build(:user, email_address: 'driver@unknowndomain.xyz')

      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to be_present
    end

    it 'skips domain check for OAuth users' do
      user = build(:user, email_address: 'driver@unknowndomain.xyz',
                          provider: 'google_oauth2', uid: 'uid-123')

      expect(user).to be_valid
    end
  end

  describe 'avatar' do
    it 'accepts a PNG photo within the size limit' do
      user = build(:user)
      user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

      expect(user).to be_valid
    end

    it 'rejects a file that is not a JPEG, PNG or WebP photo' do
      user = build(:user)
      user.avatar.attach(io: StringIO.new('plain text'), filename: 'notes.txt', content_type: 'text/plain')

      expect(user).not_to be_valid
      expect(user.errors.full_messages_for(:avatar)).to eq(['Foto deve ser JPG, PNG ou WebP'])
    end

    it 'rejects a photo larger than the size limit' do
      user = build(:user)
      oversized = file_fixture('avatar.png').binread + ('0' * User::MAX_AVATAR_BYTES)
      user.avatar.attach(io: StringIO.new(oversized), filename: 'big.png', content_type: 'image/png')

      expect(user).not_to be_valid
      expect(user.errors.full_messages_for(:avatar)).to eq(['Foto deve ter no máximo 1 MB'])
    end
  end

  describe 'pending avatar removal' do
    let(:user) { create(:user) }

    before { user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'detaches the photo on save when the removal is requested' do
      user.remove_avatar = '1'

      user.save!

      expect(user.reload.avatar).not_to be_attached
    end

    it 'keeps the photo on save when the removal flag is blank' do
      user.remove_avatar = ''

      user.save!

      expect(user.reload.avatar).to be_attached
    end

    it 'keeps the new photo when a removal is requested along with it' do
      user.avatar = { io: file_fixture('avatar.png').open, filename: 'new.png', content_type: 'image/png' }
      user.remove_avatar = '1'

      user.save!

      expect(user.reload.avatar.filename.to_s).to eq('new.png')
    end
  end

  describe '#saved_profile_changes?' do
    let(:user) { create(:user) }

    it 'is true after saving only a new photo' do
      user.avatar = { io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png' }

      user.save!

      expect(user.saved_profile_changes?).to be(true)
    end

    it 'is false after a save with nothing new' do
      reloaded = User.find(user.id)

      reloaded.save!

      expect(reloaded.saved_profile_changes?).to be(false)
    end
  end

  describe '#saved_avatar_removal?' do
    let(:user) { create(:user) }

    before { user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png') }

    it 'is true after saving a pending removal' do
      user.remove_avatar = '1'

      user.save!

      expect(user.saved_avatar_removal?).to be(true)
    end

    it 'is false after saving a new photo' do
      user.avatar = { io: file_fixture('avatar.png').open, filename: 'new.png', content_type: 'image/png' }

      user.save!

      expect(user.saved_avatar_removal?).to be(false)
    end
  end

  describe '#avatar_persisted?' do
    let(:user) { create(:user) }

    it 'is true for a saved photo' do
      user.avatar.attach(io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png')

      expect(user.avatar_persisted?).to be(true)
    end

    it 'is false while a newly chosen photo is not saved yet' do
      user.avatar = { io: file_fixture('avatar.png').open, filename: 'avatar.png', content_type: 'image/png' }

      expect(user.avatar_persisted?).to be(false)
    end
  end

  it 'is invalid when password is shorter than 8 characters' do
    user = build(:user, password: 'short', password_confirmation: 'short')

    expect(user).not_to be_valid
    expect(user.errors[:password]).to be_present
  end

  it 'is invalid when password_confirmation does not match password' do
    user = build(:user, password: 'password123', password_confirmation: 'different123')

    expect(user).not_to be_valid
    expect(user.errors[:password_confirmation]).to be_present
  end

  it 'normalizes email_address by stripping and downcasing' do
    user = create(:user, email_address: '  Driver@Gmail.Com  ')

    expect(user.email_address).to eq('driver@gmail.com')
  end

  it 'normalizes a blank phone to nil so an empty field does not count as a change' do
    user = create(:user, phone: '   ')

    expect(user.phone).to be_nil
  end

  it 'normalizes name and phone by stripping the surrounding spaces' do
    user = create(:user, name: '  Joana Motorista ', phone: ' (11) 90000-0000 ')

    expect(user.name).to eq('Joana Motorista')
    expect(user.phone).to eq('(11) 90000-0000')
  end

  it 'normalizes a blank name to nil and still rejects it as missing' do
    user = build(:user, name: '   ')

    expect(user.name).to be_nil
    expect(user).not_to be_valid
  end

  it 'authenticates with correct password' do
    user = create(:user)

    expect(User.authenticate_by(email_address: user.email_address, password: 'password123')).to eq(user)
  end

  it 'rejects authentication with wrong password' do
    user = create(:user)

    expect(User.authenticate_by(email_address: user.email_address, password: 'wrong')).to be_nil
  end

  it 'has many expenses destroyed with user' do
    user = create(:user)
    create(:expense, user: user)

    expect { user.destroy }.to change(Expense, :count).by(-1)
  end

  it 'has many earnings destroyed with user' do
    user = create(:user)
    create(:earning, user: user)

    expect { user.destroy }.to change(Earning, :count).by(-1)
  end

  describe '#first_name' do
    it 'returns the first word of the name' do
      user = build(:user, name: 'Weslley Campos')

      expect(user.first_name).to eq('Weslley')
    end

    it 'handles single-word names' do
      user = build(:user, name: 'Weslley')

      expect(user.first_name).to eq('Weslley')
    end

    it 'returns nil when the name is blank' do
      user = build(:user, name: nil)

      expect(user.first_name).to be_nil
    end
  end

  describe '#changing_credentials?' do
    it 'is true when the email address is changing' do
      user = create(:user, email_address: 'old@gmail.com')

      user.email_address = 'new@gmail.com'

      expect(user.changing_credentials?).to be(true)
    end

    it 'is true when the password is changing' do
      user = create(:user)

      user.password = 'newpassword123'

      expect(user.changing_credentials?).to be(true)
    end

    it 'is false when only the name and phone are changing' do
      user = create(:user)

      user.assign_attributes(name: 'Outro Nome', phone: '(11) 90000-0000')

      expect(user.changing_credentials?).to be(false)
    end
  end

  describe '#revoke_sessions_except' do
    it 'destroys the other sessions and keeps the given one' do
      user = create(:user)
      kept = user.sessions.create!(user_agent: 'kept', ip_address: '1.1.1.1')
      other = user.sessions.create!(user_agent: 'other', ip_address: '2.2.2.2')

      user.revoke_sessions_except(kept)

      expect(user.sessions.reload).to contain_exactly(kept)
      expect(Session.exists?(other.id)).to be(false)
    end

    it 'destroys every session when given nil' do
      user = create(:user)
      user.sessions.create!(user_agent: 'a', ip_address: '1.1.1.1')
      user.sessions.create!(user_agent: 'b', ip_address: '2.2.2.2')

      user.revoke_sessions_except(nil)

      expect(user.sessions.reload).to be_empty
    end
  end

  describe 'password_reset token' do
    it 'generates a token and finds the user back by it' do
      user = create(:user)

      token = user.password_reset_token

      expect(User.find_by_password_reset_token!(token)).to eq(user)
    end

    it 'raises InvalidSignature when the token string is malformed' do
      expect { User.find_by_password_reset_token!('not-a-real-token') }
        .to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
    end

    it 'invalidates previous tokens when the password changes' do
      user = create(:user)
      token = user.password_reset_token

      user.update!(password: 'newpassword123', password_confirmation: 'newpassword123')

      expect { User.find_by_password_reset_token!(token) }
        .to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
    end

    it 'expires the token after 15 minutes' do
      user = create(:user)
      token = user.password_reset_token

      travel_to 16.minutes.from_now do
        expect { User.find_by_password_reset_token!(token) }
          .to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
      end
    end
  end

  describe 'vehicle association' do
    it 'has one vehicle and destroys it when user is destroyed' do
      user = create(:user)
      create(:vehicle, user: user)

      expect { user.destroy }.to change(Vehicle, :count).by(-1)
    end
  end

  describe 'caju usage association' do
    it 'deletes the monthly Caju usage when the user is destroyed' do
      user = create(:user)
      create(:caju_usage, user: user)

      expect { user.destroy }.to change(CajuUsage, :count).by(-1)
    end
  end

  describe '.find_or_create_from_oauth' do
    let(:auth) do
      OmniAuth::AuthHash.new(
        provider: 'google_oauth2',
        uid:      '1234567890',
        info:     { email: 'oauth-user@gmail.com', name: 'OAuth User' }
      )
    end

    it 'creates a new user when provider and uid do not exist' do
      expect { User.find_or_create_from_oauth(auth) }.to change(User, :count).by(1)
    end

    it 'sets provider, uid and a random password on new oauth users' do
      user = User.find_or_create_from_oauth(auth)

      expect(user.provider).to eq('google_oauth2')
      expect(user.uid).to eq('1234567890')
      expect(user.email_address).to eq('oauth-user@gmail.com')
      expect(user.password_digest).to be_present
    end

    it 'returns the existing user when provider and uid already exist' do
      existing = User.find_or_create_from_oauth(auth)

      expect { User.find_or_create_from_oauth(auth) }.not_to change(User, :count)
      expect(User.find_or_create_from_oauth(auth)).to eq(existing)
    end

    it 'links provider and uid to an existing user with matching email' do
      existing = create(:user, email_address: 'oauth-user@gmail.com')

      result = User.find_or_create_from_oauth(auth)

      expect(result).to eq(existing)
      expect(existing.reload.provider).to eq('google_oauth2')
      expect(existing.uid).to eq('1234567890')
    end

    it 'falls back to the email local-part when the provider omits name' do
      anon_auth = OmniAuth::AuthHash.new(
        provider: 'google_oauth2',
        uid:      'no-name-123',
        info:     { email: 'no-name@gmail.com', name: nil }
      )

      user = User.find_or_create_from_oauth(anon_auth)

      expect(user).to be_persisted
      expect(user.name).to eq('no-name')
    end
  end

  describe 'plan' do
    it 'starts on the free plan' do
      user = create(:user)

      expect(user).to be_free
    end

    it 'answers pro? for a subscriber' do
      user = create(:user, :pro)

      expect(user).to be_pro
    end

    it 'exposes the billing period of a subscriber' do
      user = create(:user, :pro)

      expect(user.plan_billing).to eq('yearly')
    end

    it 'accepts a free user without billing data' do
      user = build(:user, plan: :free, plan_billing: nil, plan_since: nil)

      expect(user).to be_valid
    end

    it 'rejects a pro user without billing data' do
      user = build(:user, plan: :pro, plan_billing: nil, plan_since: nil)

      expect(user).not_to be_valid
      expect(user.errors[:plan_billing]).to be_present
      expect(user.errors[:plan_since]).to be_present
    end

    it 'rejects an unknown billing period' do
      user = build(:user, :pro)
      user.plan_billing = 'weekly'

      expect(user).not_to be_valid
    end
  end

  describe 'notification preferences' do
    it 'defaults to every kind enabled' do
      user = create(:user)

      expect(user.notification_settings.disabled_kinds).to eq([])
    end

    it 'persists a disabled kind through the value object' do
      user = create(:user)

      user.notification_settings = user.notification_settings.with('log_reminder', false)
      user.save!

      expect(user.reload.notification_preferences).to eq('log_reminder' => false)
    end

    it 'rejects an unknown kind' do
      user = build(:user, notification_preferences: { 'foo' => false })

      expect(user).not_to be_valid
    end

    it 'accepts a known disabled kind' do
      user = build(:user, notification_preferences: { 'tank_low' => false })

      expect(user).to be_valid
    end

    it 'rejects a true value for a known kind' do
      user = build(:user, notification_preferences: { 'tank_low' => true })

      expect(user).not_to be_valid
    end
  end

  describe '#visible_notifications' do
    it 'hides every notification of a disabled kind, read or unread' do
      user = create(:user, notification_preferences: { 'log_reminder' => false })
      create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })
      create(:notification, user: user, kind: 'log_reminder', read_at: Time.current)

      expect(user.visible_notifications.pluck(:kind)).to contain_exactly('tank_low')
    end

    it 'shows them again once the kind is re-enabled' do
      user = create(:user, notification_preferences: { 'log_reminder' => false })
      create(:notification, user: user, kind: 'log_reminder')

      user.update!(notification_settings: user.notification_settings.with('log_reminder', true))

      expect(user.visible_notifications.pluck(:kind)).to contain_exactly('log_reminder')
    end

    it 'keeps dismissed notifications hidden' do
      user = create(:user)
      create(:notification, user: user, dismissed_at: Time.current)

      expect(user.visible_notifications).to be_empty
    end

    it 'hides read notifications past the retention but keeps old unread ones' do
      user = create(:user)
      fresh_read = create(:notification, user: user, read_at: 2.days.ago)
      old_unread = create(:notification, user: user, created_at: 1.month.ago)
      create(:notification, user: user, read_at: 8.days.ago)

      expect(user.visible_notifications).to contain_exactly(fresh_read, old_unread)
    end
  end

  describe '#unread_notifications_count' do
    it 'counts only the visible unread notifications' do
      user = create(:user, notification_preferences: { 'tank_low' => false })
      create(:notification, user: user)
      create(:notification, user: user, read_at: Time.current)
      create(:notification, user: user, dismissed_at: Time.current)
      create(:notification, user: user, kind: 'tank_low', data: { 'status' => 'negative' })

      expect(user.unread_notifications_count).to eq(1)
    end
  end

  it { is_expected.to have_many(:push_subscriptions).dependent(:destroy) }
end
