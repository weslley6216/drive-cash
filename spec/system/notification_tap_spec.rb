require 'rails_helper'

RSpec.describe 'Tapping a push notification', type: :system, js: true do
  let(:user) { create(:user) }
  let(:week_start) { (Date.current.beginning_of_week - 1.week).iso8601 }
  let(:notification) do
    create(:notification, user: user, kind: 'weekly_summary', data: { 'week_start' => week_start, 'profit' => 350.0, 'trips' => 4 })
  end

  before do
    login_as(user)
    install_app
  end

  it 'reaches the notification when the phone launches the closed app at the home screen' do
    close_app
    receive_push(notification)

    tap_notification_as_the_app_launches
    visit root_path

    expect(page).to have_current_path(weekly_summary_path(week_start))
    expect(notification.reload.read_at).to be_present
    expect(page).to fit_the_phone_width
  end

  it 'reaches the notification when the phone opens the home screen instead of the tapped url' do
    close_app
    receive_push(notification)

    tap_notification
    visit root_path

    expect(page).to have_current_path(weekly_summary_path(week_start))
    expect(opened_windows).to eq([open_notification_path(notification)])
  end

  it 'reaches the notification when the app is already open' do
    receive_push(notification)

    tap_notification

    expect(page).to have_current_path(weekly_summary_path(week_start))
    expect(opened_windows).to be_empty
  end

  it 'reaches the action destination when the inline action is tapped' do
    reminder = create(:notification, user: user, kind: 'log_reminder', data: { 'date' => Date.current.iso8601 })
    receive_push(reminder)

    tap_notification(action: 'inline')

    expect(page).to have_current_path(new_record_path(date: Date.yesterday.iso8601))
  end

  it 'reaches the notification when the phone brings back a suspended app that missed the message' do
    receive_push(notification)
    lose_messages_to_the_app
    tap_notification

    bring_app_to_the_foreground

    expect(page).to have_current_path(weekly_summary_path(week_start))
  end

  it 'opens the notification only once when the phone goes straight to the tapped url' do
    close_app
    receive_push(notification)
    tap_notification

    visit open_notification_path(notification)

    expect(page).to have_current_path(weekly_summary_path(week_start))
    expect(notification_openings).to eq([open_notification_path(notification)])
  end

  it 'stays at the home screen when the tap is older than a minute' do
    close_app
    receive_push(notification)
    tap_notification
    age_pending_tap(2.minutes)

    visit root_path

    expect(notification_openings).to be_empty
    expect(page).to have_current_path(root_path)
  end
end
