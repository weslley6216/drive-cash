module PushFake
  SCRIPT = <<~JS.freeze
    window.__permission = %<permission>s
    window.__permissionRequests = 0
    window.__subscription = null
    class FakeNotification {
      static get permission() { return window.__permission }
      static async requestPermission() {
        window.__permissionRequests++
        if (window.__permission === 'default') window.__permission = 'granted'
        return window.__permission
      }
    }
    window.Notification = FakeNotification
    window.PushManager = window.PushManager || function () {}
    const pushManager = {
      getSubscription: async () => window.__subscription,
      subscribe: async () => {
        window.__subscription = {
          endpoint: 'https://push.example/fake-device',
          toJSON: () => ({ endpoint: 'https://push.example/fake-device',
                           keys: { p256dh: %<p256dh>s, auth: 'YXV0aC1zZWNyZXQtMTY' } }),
          unsubscribe: async () => { window.__subscription = null; return true }
        }
        return window.__subscription
      }
    }
    Object.defineProperty(navigator, 'serviceWorker', {
      configurable: true,
      value: { register: async () => ({}), ready: Promise.resolve({ pushManager }) }
    })
    %<platform>s
  JS

  IOS_BROWSER = <<~JS.freeze
    Object.defineProperty(navigator, 'userAgent', { get: () => 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) Safari/604.1' })
    Object.defineProperty(navigator, 'standalone', { get: () => false })
  JS

  def install_fake_push(permission: 'default', ios_browser: false)
    p256dh = FactoryBot.build(:push_subscription).p256dh
    source = format(SCRIPT, permission: permission.to_json, p256dh: p256dh.to_json, platform: ios_browser ? IOS_BROWSER : '')
    page.driver.browser.page.command('Page.addScriptToEvaluateOnNewDocument', source: source)
  end
end

RSpec.configure do |config|
  config.include PushFake, type: :system
end
