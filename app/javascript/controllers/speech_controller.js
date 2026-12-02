import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import VoiceWave from "utils/voice_wave"

const UNDERSTOOD_DELAY_MS = 700
const NOTICE_MS = 4000
const LEVEL_GAIN = 4
const ACCEPT = "text/vnd.turbo-stream.html, application/json"

export default class extends Controller {
  static values = { transcriptionUrl: String, maxSeconds: Number }

  static targets = [
    "input", "mic", "voice", "backdrop", "sheet", "panel", "phaseDot", "phaseLabel",
    "hint", "transcript", "timer", "wave", "sendIcon", "checkIcon", "notice", "noticeText"
  ]

  connect() {
    this.state = "closed"
    this.attempt = 0
    this.listeningLabel = this.phaseLabelTarget.textContent
    this.reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.wave = new VoiceWave(Array.from(this.waveTarget.querySelectorAll("span")), { reducedMotion: this.reducedMotion })

    this.supported = !!(navigator.mediaDevices?.getUserMedia && window.MediaRecorder)
    if (!this.supported) this.micTarget.classList.add("hidden")
  }

  disconnect() {
    clearTimeout(this.noticeTimeout)
    this.stopTimer()
    this.wave.stop()
    this.abortController?.abort()
    this.finishRecording()
    this.releaseMicrophone()
  }

  async open() {
    if (!this.supported || this.inputTarget.readOnly) return

    this.attempt++
    const attempt = this.attempt
    this.state = "listening"
    this.showPanel()
    this.resetPanelUI()
    this.wave.reset()
    this.wave.start()
    this.startTimer()
    this.panelTarget.focus()

    const AudioContextClass = window.AudioContext || window.webkitAudioContext
    const audioContext = new AudioContextClass()
    audioContext.resume()

    let stream
    try {
      stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    } catch (error) {
      audioContext.close()
      if (attempt === this.attempt) {
        this.fail(error.name === "NotAllowedError" || error.name === "SecurityError" ? "denied" : "failed")
      }
      return
    }

    if (attempt !== this.attempt || this.state !== "listening") {
      stream.getTracks().forEach((track) => track.stop())
      audioContext.close()
      return
    }

    this.audioContext = audioContext
    this.stream = stream

    const source = audioContext.createMediaStreamSource(stream)
    this.analyser = audioContext.createAnalyser()
    source.connect(this.analyser)

    const recorder = new MediaRecorder(stream)
    const chunks = []
    recorder.ondataavailable = (event) => chunks.push(event.data)
    recorder.onstop = () => {
      this.releaseMicrophone()
      if (this.state === "transcribing") this.upload(new Blob(chunks, { type: recorder.mimeType }))
    }
    this.recorder = recorder
    recorder.start()

    this.startLevelLoop()
    this.capTimeout = setTimeout(() => this.send(), this.maxSecondsValue * 1000)
  }

  send() {
    if (this.state !== "listening" || this.recorder?.state !== "recording") return

    this.state = "transcribing"
    this.showTranscribing()
    this.recorder.stop()
  }

  sendWithEnter(event) {
    if (this.state !== "listening") return

    event.preventDefault()
    this.send()
  }

  cancel() {
    if (this.state !== "listening" && this.state !== "transcribing") return

    this.state = "cancelled"
    this.abortController?.abort()
    this.finishRecording()
    this.closePanel()
  }

  upload(blob) {
    if (blob.size === 0) {
      this.fail("silence")
      return
    }

    const extension = blob.type.split(";")[0].split("/")[1]
    const body = new FormData()
    body.append("audio", blob, `voice.${extension}`)

    const attempt = this.attempt
    this.abortController = new AbortController()

    fetch(this.transcriptionUrlValue, {
      method:  "POST",
      body,
      signal:  this.abortController.signal,
      headers: {
        "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content,
        Accept:         ACCEPT
      }
    }).then(async (response) => {
      if (attempt !== this.attempt || this.state !== "transcribing") return

      const contentType = response.headers.get("content-type") || ""
      if (contentType.includes("turbo-stream")) {
        this.closePanel()
        Turbo.renderStreamMessage(await response.text())
        return
      }

      const json = await response.json()
      if (response.ok) {
        this.understand(json.text)
      } else {
        this.fail(json.error === "silence" ? "silence" : "failed")
      }
    }).catch((error) => {
      if (error.name === "AbortError") return
      if (attempt !== this.attempt || this.state !== "transcribing") return

      this.fail("failed")
    })
  }

  understand(text) {
    this.state = "understood"
    this.phaseDotTarget.classList.remove("bg-violet-500", "animate-pulse")
    this.phaseDotTarget.classList.add("bg-emerald-500")
    this.phaseLabelTarget.classList.remove("text-violet-600")
    this.phaseLabelTarget.classList.add("text-emerald-600")
    this.phaseLabelTarget.textContent = this.phaseLabelTarget.dataset.understoodLabel
    this.sendIconTarget.classList.add("hidden")
    this.checkIconTarget.classList.remove("hidden")
    this.transcriptTarget.textContent = text
    this.inputTarget.value = text
    this.voiceTarget.value = "1"

    setTimeout(() => {
      this.closePanel()
      this.inputTarget.form.requestSubmit()
    }, UNDERSTOOD_DELAY_MS)
  }

  fail(kind) {
    this.state = "failed"
    this.closePanel()
    this.finishRecording()
    this.releaseMicrophone()
    this.noticeTextTarget.textContent = this.noticeTarget.dataset[kind]
    this.noticeTarget.classList.remove("hidden")
    clearTimeout(this.noticeTimeout)
    this.noticeTimeout = setTimeout(() => this.noticeTarget.classList.add("hidden"), NOTICE_MS)
  }

  showPanel() {
    if (this.hideSheet) {
      this.sheetTarget.removeEventListener("transitionend", this.hideSheet)
      this.hideSheet = null
    }

    this.backdropTarget.classList.remove("opacity-0", "pointer-events-none")
    this.sheetTarget.classList.remove("invisible")

    if (this.reducedMotion) {
      this.sheetTarget.classList.replace("translate-y-[105%]", "translate-y-0")
    } else {
      requestAnimationFrame(() => this.sheetTarget.classList.replace("translate-y-[105%]", "translate-y-0"))
    }
  }

  closePanel() {
    this.sheetTarget.classList.replace("translate-y-0", "translate-y-[105%]")
    this.backdropTarget.classList.add("opacity-0", "pointer-events-none")
    this.wave.stop()
    this.stopTimer()

    if (this.reducedMotion) {
      this.sheetTarget.classList.add("invisible")
    } else {
      this.hideSheet = () => this.sheetTarget.classList.add("invisible")
      this.sheetTarget.addEventListener("transitionend", this.hideSheet, { once: true })
    }
  }

  resetPanelUI() {
    this.transcriptTarget.textContent = ""
    this.hintTarget.classList.remove("hidden")
    this.phaseDotTarget.classList.remove("bg-emerald-500")
    this.phaseDotTarget.classList.add("bg-violet-500", "animate-pulse")
    this.phaseLabelTarget.classList.remove("text-emerald-600")
    this.phaseLabelTarget.classList.add("text-violet-600")
    this.phaseLabelTarget.textContent = this.listeningLabel
    this.sendIconTarget.classList.remove("hidden")
    this.checkIconTarget.classList.add("hidden")
    this.timerTarget.textContent = "0:00"
  }

  showTranscribing() {
    this.phaseLabelTarget.textContent = this.phaseLabelTarget.dataset.transcribingLabel
    this.hintTarget.classList.add("hidden")
    this.wave.stop()
    this.wave.reset()
    this.stopLevelLoop()
    this.stopTimer()
    clearTimeout(this.capTimeout)
  }

  startTimer() {
    this.timerStart = Date.now()
    this.timerInterval = setInterval(() => this.renderTimer(), 1000)
  }

  renderTimer() {
    const elapsedSeconds = Math.floor((Date.now() - this.timerStart) / 1000)
    const minutes = Math.floor(elapsedSeconds / 60)
    const seconds = String(elapsedSeconds % 60).padStart(2, "0")
    this.timerTarget.textContent = `${minutes}:${seconds}`
  }

  stopTimer() {
    clearInterval(this.timerInterval)
  }

  startLevelLoop() {
    const buffer = new Uint8Array(this.analyser.fftSize)

    const tick = () => {
      this.analyser.getByteTimeDomainData(buffer)

      let sumSquares = 0
      for (const sample of buffer) {
        const normalized = (sample - 128) / 128
        sumSquares += normalized * normalized
      }

      const rms = Math.sqrt(sumSquares / buffer.length) * LEVEL_GAIN
      this.wave.level(Math.min(1, rms))
      this.levelFrame = requestAnimationFrame(tick)
    }

    tick()
  }

  stopLevelLoop() {
    cancelAnimationFrame(this.levelFrame)
  }

  finishRecording() {
    clearTimeout(this.capTimeout)
    this.stopLevelLoop()
    if (this.recorder && this.recorder.state === "recording") {
      this.recorder.stop()
    }
  }

  releaseMicrophone() {
    this.stream?.getTracks().forEach((track) => track.stop())
    this.audioContext?.close()
    this.stream = null
    this.audioContext = null
    this.analyser = null
    this.recorder = null
  }
}
