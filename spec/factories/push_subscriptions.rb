FactoryBot.define do
  factory :push_subscription do
    user
    sequence(:endpoint) { |offset| "https://fcm.googleapis.com/fcm/send/device-#{offset}" }
    p256dh { Base64.urlsafe_encode64(OpenSSL::PKey::EC.generate('prime256v1').public_key.to_bn.to_s(2), padding: false) }
    auth { Base64.urlsafe_encode64(SecureRandom.random_bytes(16), padding: false) }
    user_agent { 'Mozilla/5.0 (Linux; Android 14) Chrome/131.0' }
  end
end
