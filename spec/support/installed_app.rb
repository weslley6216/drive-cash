module InstalledApp
  TAP_CACHE = "caches.open('notification-tap')".freeze

  IOS_LAUNCH = <<~JS.freeze
    const inert = () => Promise.reject(new TypeError('Document is not fully active'))
    WindowClient.prototype.navigate = inert
    WindowClient.prototype.focus = inert
    self.openedWindows = []
    Clients.prototype.openWindow = async (url) => { self.openedWindows.push(url); return null }
    true
  JS

  TAP = <<~JS.freeze
    (async () => {
      const windows = () => self.clients.matchAll({ type: 'window', includeUncontrolled: true })
      const appWindows = async () => (await windows()).filter((client) => client.url.startsWith(self.location.origin))
      while (%<wait_for_window>s && !(await appWindows()).length) await new Promise((resolve) => setTimeout(resolve, 1))
      const [notification] = await self.registration.getNotifications()
      const event = new NotificationEvent('notificationclick', { notification, action: %<action>s })
      let handled
      Object.defineProperty(event, 'waitUntil', { value: (promise) => { handled = promise } })
      self.dispatchEvent(event)
      await Promise.resolve(handled).catch(() => {})
      return true
    })()
  JS

  def install_app
    browser = page.driver.browser
    browser.command('Browser.grantPermissions', origin: page.server_url, permissions: %w[notifications],
                                                browserContextId: browser.default_context.id)
    page.evaluate_async_script('navigator.serviceWorker.ready.then(() => arguments[0](true))')
    browser.page.on('ServiceWorker.workerRegistrationUpdated') do |params|
      @registration_id = params['registrations'].last&.fetch('registrationId') || @registration_id
    end
    browser.page.command('ServiceWorker.enable')
    wait_until { @registration_id }
    in_worker(IOS_LAUNCH)
  end

  def close_app = visit('about:blank')

  def receive_push(notification)
    payload = Notifications::PushPayload.call(notification, badge_count: 1).to_json
    page.driver.browser.page.command('ServiceWorker.deliverPushMessage', origin: page.server_url, registrationId: @registration_id,
                                                                         data: payload)
    wait_until { in_worker('self.registration.getNotifications().then((shown) => shown.length)').positive? }
  end

  def tap_notification(action: '')
    in_worker(format(TAP, action: action.to_json, wait_for_window: false))
  end

  def tap_notification_as_the_app_launches
    in_worker(format(TAP, action: '""', wait_for_window: true), await: false)
  end

  def opened_windows = in_worker('self.openedWindows')

  def pending_tap
    in_worker("#{TAP_CACHE}.then((cache) => cache.match('/notification-tap')).then((tap) => tap ? tap.json() : null)")
  end

  def age_pending_tap(duration)
    tap = pending_tap
    aged_tap = tap.merge('at' => tap['at'] - duration.in_milliseconds)
    in_worker("#{TAP_CACHE}.then((cache) => cache.put('/notification-tap', Response.json(#{aged_tap.to_json})))")
  end

  def lose_messages_to_the_app = in_worker('Client.prototype.postMessage = () => {}; true')

  def bring_app_to_the_foreground
    page.execute_script("document.dispatchEvent(new Event('visibilitychange'))")
  end

  def notification_openings
    network = page.driver.browser.page.network
    wait_until { pending_tap.nil? }
    network.wait_idle!
    network.traffic.map(&:url).grep(%r{/notifications/\d+/open}).map { |url| URI(url).request_uri }
  end

  def in_worker(expression, await: true)
    reply = service_worker.command('Runtime.evaluate', expression: expression, awaitPromise: await, returnByValue: true)
    raise reply['exceptionDetails'].to_json if reply['exceptionDetails']

    reply.dig('result', 'value')
  end

  def service_worker
    context = page.driver.browser.default_context
    context.attach_target(context.service_workers.last.id).worker
  end
end

RSpec.configure do |config|
  config.include InstalledApp, type: :system
end
