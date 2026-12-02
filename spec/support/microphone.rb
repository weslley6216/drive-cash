module MicrophoneFake
  FAKE = <<~JS.freeze
    window.__recorders = 0
    window.__stoppedTracks = 0
    window.__micLevel = 128
    window.__audioBytes = 'fake-audio'

    Object.defineProperty(navigator, 'mediaDevices', {
      configurable: true,
      value: {
        getUserMedia: async () => {
          if (window.__micDenied) throw new DOMException('Permission denied', 'NotAllowedError')
          const track = { stop() { window.__stoppedTracks++ } }
          return { getTracks: () => [track] }
        }
      }
    })

    class FakeMediaRecorder {
      constructor(stream) {
        this.stream = stream
        this.mimeType = 'audio/webm;codecs=opus'
        this.state = 'inactive'
        window.__recorders++
        window.__recorder = this
      }
      start() {
        const sheet = document.querySelector('[data-speech-target="sheet"]')
        this.panelOpenAtStart = !!sheet && !sheet.classList.contains('invisible')
        this.state = 'recording'
      }
      stop() {
        this.state = 'inactive'
        this.ondataavailable && this.ondataavailable({ data: new Blob([window.__audioBytes], { type: this.mimeType }) })
        this.onstop && this.onstop()
      }
    }

    class FakeAudioContext {
      createMediaStreamSource() { return { connect() {} } }
      createAnalyser() {
        return { fftSize: 2048, getByteTimeDomainData(samples) { samples.fill(window.__micLevel) } }
      }
      resume() { return Promise.resolve() }
      close() { return Promise.resolve() }
    }

    window.MediaRecorder = FakeMediaRecorder
    window.AudioContext = FakeAudioContext
    window.webkitAudioContext = FakeAudioContext
  JS

  def install_fake_microphone
    page.driver.browser.page.command('Page.addScriptToEvaluateOnNewDocument', source: FAKE)
  end

  def remove_media_recorder
    page.driver.browser.page.command('Page.addScriptToEvaluateOnNewDocument', source: 'delete window.MediaRecorder')
  end

  def deny_microphone
    page.execute_script('window.__micDenied = true')
  end

  def speak_loudly
    page.execute_script('window.__micLevel = 220')
  end

  def record_nothing
    page.execute_script("window.__audioBytes = ''")
  end

  def cap_recording_at(seconds)
    page.execute_script(
      "document.querySelector('[data-controller~=\"speech\"]').dataset.speechMaxSecondsValue = arguments[0]",
      seconds.to_s
    )
  end

  def wait_for_sheet_transition
    page.evaluate_async_script(<<~JS)
      const callback = arguments[arguments.length - 1]
      const sheet = document.querySelector('[data-speech-target="sheet"]')
      const done = () => callback(true)
      sheet.addEventListener('transitionend', done, { once: true })
      setTimeout(done, 500)
    JS
  end
end

RSpec.configure do |config|
  config.include MicrophoneFake, type: :system
end
