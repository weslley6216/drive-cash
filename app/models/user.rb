class User < ApplicationRecord
  ALLOWED_EMAIL_DOMAINS = %w[
    gmail.com hotmail.com outlook.com yahoo.com icloud.com
    live.com uol.com.br bol.com.br terra.com.br protonmail.com
  ].freeze
  AVATAR_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_AVATAR_BYTES = 1.megabyte

  has_secure_password

  enum :plan, { free: 0, pro: 1 }, default: :free
  enum :plan_billing, { monthly: 0, yearly: 1 }, prefix: true, validate: { allow_nil: true }

  has_many :sessions, dependent: :destroy
  has_many :expenses, dependent: :destroy
  has_many :earnings, dependent: :destroy
  has_many :goals, dependent: :destroy
  has_many :exports, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :push_subscriptions, dependent: :destroy
  has_many :caju_usages, dependent: :delete_all
  has_one :vehicle, dependent: :destroy
  has_one_attached :avatar

  before_save :remove_pending_avatar
  after_save :capture_avatar_change

  composed_of :notification_settings,
              class_name: 'Notifications::Preferences',
              mapping:    { notification_preferences: :to_h }

  generates_token_for :password_reset, expires_in: 15.minutes do
    password_salt.last(10)
  end

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :email_domain_allowed, if: -> { provider.blank? && email_address.present? }
  validates :password, length: { minimum: 8 }, if: -> { password.present? }
  validates :password_confirmation, presence: true, if: -> { password.present? }
  validates :plan_billing, :plan_since, presence: true, if: :pro?
  validate :notification_preferences_known
  validate :avatar_acceptable, if: -> { avatar.attached? }

  normalizes :email_address, with: ->(value) { value.strip.downcase }
  normalizes :name, :phone, with: ->(value) { value.strip.presence }

  def remove_avatar=(value)
    @remove_avatar = ActiveModel::Type::Boolean.new.cast(value)
  end

  def saved_change_to_avatar? = @saved_change_to_avatar.present?

  def saved_avatar_removal? = saved_change_to_avatar? && !avatar.attached?

  def saved_profile_changes? = saved_changes? || saved_change_to_avatar?

  def avatar_persisted? = avatar.attached? && avatar.blob.persisted?

  def first_name = name&.split&.first

  def visible_notifications = notifications.visible.retained.where.not(kind: notification_settings.disabled_kinds)

  def unread_notifications_count = visible_notifications.unread.count

  def changing_credentials?
    will_save_change_to_email_address? || will_save_change_to_password_digest?
  end

  def revoke_sessions_except(session)
    sessions.where.not(id: session&.id).destroy_all
  end

  def self.find_or_create_from_oauth(auth)
    existing = find_by(provider: auth.provider, uid: auth.uid)
    return existing if existing

    by_email = find_by(email_address: auth.info.email)
    if by_email
      by_email.update!(provider: auth.provider, uid: auth.uid)
      return by_email
    end

    random_password = SecureRandom.hex(16)
    create!(
      name:                  oauth_name(auth),
      email_address:         auth.info.email,
      provider:              auth.provider,
      uid:                   auth.uid,
      password:              random_password,
      password_confirmation: random_password
    )
  end

  def self.oauth_name(auth)
    auth.info[:name].presence || auth.info.email.to_s.split('@').first
  end
  private_class_method :oauth_name

  private

  def email_domain_allowed
    domain = email_address.to_s.split('@').last.downcase
    errors.add(:email_address, :domain_not_allowed) unless ALLOWED_EMAIL_DOMAINS.include?(domain)
  end

  def notification_preferences_known
    valid = notification_preferences.all? { |kind, enabled| Notifications::Registry::KINDS.include?(kind) && enabled == false }
    errors.add(:notification_preferences, :invalid) unless valid
  end

  def avatar_acceptable
    errors.add(:avatar, :content_type_invalid) unless AVATAR_CONTENT_TYPES.include?(avatar.blob.content_type)
    errors.add(:avatar, :too_large) if avatar.blob.byte_size > MAX_AVATAR_BYTES
  end

  def remove_pending_avatar
    self.avatar = nil if @remove_avatar && avatar.attached? && !attachment_changes.key?('avatar')
  end

  def capture_avatar_change
    @saved_change_to_avatar = attachment_changes.key?('avatar')
  end
end
