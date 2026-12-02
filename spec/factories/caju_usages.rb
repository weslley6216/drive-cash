FactoryBot.define do
  factory :caju_usage do
    user
    month { Date.current.beginning_of_month }
    messages_count { 0 }
  end
end
