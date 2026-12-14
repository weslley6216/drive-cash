// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import { Turbo } from "@hotwired/turbo-rails"
import "controllers"
import { followNotificationTaps } from "utils/notification_tap"

Turbo.setProgressBarDelay(150)

if ("serviceWorker" in navigator) {
  navigator.serviceWorker.register("/service-worker.js")
  if ("caches" in window) followNotificationTaps()
}
