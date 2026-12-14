<p align="center">
  <img src=".github/app-icon.png" alt="Transcri App Icon" width="120" height="120">
</p>

<h1 align="center">Transcri</h1>

<p align="center">
  <strong>The Free, 100% Open-Source Wispr Flow Alternative for macOS.</strong><br>
  On-device live voice-to-text in Liquid Glass — powered by <strong>Parakeet v3</strong>, a voice-reactive <strong>Metal Liquid Orb</strong>, and <strong>Apple Intelligence / Local AI Modes</strong>.
</p>

<p align="center">
  <a href="https://github.com/navidreko/Transcri/releases/latest">
    <img src="https://img.shields.io/github/v/release/navidreko/Transcri?style=for-the-badge&color=F28FC7&labelColor=18142C" alt="Latest Release">
  </a>
  <img src="https://img.shields.io/badge/Free_%26_Open_Source-MIT-FF7890?style=for-the-badge&labelColor=18142C" alt="Free & Open Source">
  <img src="https://img.shields.io/badge/100%25_On--Device-Private-D657D1?style=for-the-badge&labelColor=18142C" alt="100% On-Device">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-7B53FF?style=for-the-badge&labelColor=18142C" alt="macOS 14.0+">
  <img src="https://img.shields.io/badge/Apple_Silicon-Native-ffffff?style=for-the-badge&labelColor=18142C" alt="Apple Silicon">
</p>

<p align="center">
  <a href="https://github.com/navidreko/Transcri/releases/latest/download/Transcri-0.3.1.zip"><strong>Download Transcri v0.3.1 (.zip)</strong></a>
  ·
  <a href="#transcri-vs-wispr-flow">Why Transcri?</a>
  ·
  <a href="#features">Features</a>
  ·
  <a href="#quick-start">Quick Start</a>
  ·
  <a href="#build-from-source">Build from Source</a>
</p>

<p align="center">
  <img src=".github/showcase-hero.png" alt="Transcri Live Transcription HUD, Liquid Glass Settings & Menu Bar Popover" width="100%">
</p>

---

## Transcri vs. Wispr Flow

No subscriptions, no accounts, no audio leaving your Mac. **Transcri** gives everyone the full Wispr Flow experience — completely free and open source under MIT.

| | **Transcri** | **Wispr Flow** |
| :--- | :--- | :--- |
| **Price** | **Free forever (MIT Open Source)** | Subscription / usage limits |
| **Privacy** | **100% on-device** (Parakeet v3 + Apple Intelligence / Ollama) | Cloud-based processing |
| **Account Required** | **No** | Yes |
| **Live Transcription HUD** | **Yes** — top-center Metal Liquid Glass Orb expanding live | Yes |
| **AI Modes (Clean Up, Email, Bullets, Custom)** | **Yes** — drag & drop, fully editable prompts, live preview | Yes |
| **Native Mac Mic Key (F5)** | **Yes** — replaces macOS Dictation popup cleanly via HID | Yes |
| **Custom LLM / Bring Your Own API** | **Yes** — Apple Intelligence, Ollama, OpenAI, Groq, LM Studio | No |

---

## Features

- **Native Mac Microphone Key (F5):** Remaps the hardware Dictation key (`0xC000000CF → F18`) via `hidutil` while Transcri runs so macOS's *"Enable Dictation?"* popup never gets in the way — and cleanly restores it on quit.
- **Parakeet v3 + Instant Live Text:** Runs `parakeet-tdt-0.6b-v3-coreml` natively on the Apple Neural Engine (~110× real-time) across **25 European languages (German, English, French, Spanish, …)** with full-context live preview and silence gating.
- **Voice-Reactive Metal Liquid Orb:** Custom 60 fps Metal shader HUD anchored top-center that reacts to 3 real-time voice frequency bands (`low` / `mid` / `high`) and expands smoothly downward as you speak.
- **Wispr-Flow-Style AI Modes:** Switch between **Raw**, **Clean Up**, **Email**, **Bullet Points**, or create your own custom prompts with drag-and-drop ordering and a built-in Live Preview tester.
- **Apple Intelligence Built-In:** Uses macOS 26's on-device `FoundationModels` out of the box — zero downloads, zero API keys. Also includes 1-click local **Ollama** model downloads (`Gemma 3 1B`, `Qwen 2.5 1.5B`, `Llama 3.2 1B/3B`, `Gemma 3 4B`) and any OpenAI-compatible endpoint.
- **Liquid Glass Menu Bar Popover:** Compact status bar panel with live Orb, Record button, Mode pills, and an **always-open horizontal History carousel** for 1-click copy or re-transcription.
- **Whisper Large v3 Turbo (Optional):** Switch anytime in Settings to local `whisper.cpp` (`ggml-large-v3-turbo-q5_0` + Silero VAD).

---

## Quick Start

1. **[Download `Transcri-0.3.1.zip`](https://github.com/navidreko/Transcri/releases/latest/download/Transcri-0.3.1.zip)** and unzip it.
2. Drag **`App/Transcri.app`** into your **`/Applications`** folder.
3. Launch **Transcri** *(first launch for ad-hoc signed builds: right-click → **Open**, or run `xattr -dr com.apple.quarantine /Applications/Transcri.app`)*.
4. Follow the **Welcome Screen** to grant:
   - **Microphone** — to capture speech
   - **Accessibility** & **Input Monitoring** — for global hotkeys & the Mac Mic (F5) key
5. Press the **Mac Microphone key (F5)** to start speaking, press again to paste — or press **`Esc`** to cancel.

---

## Build from Source

Requires **macOS 14.0+** and **Swift 6.0+** (Swift Package Manager — no Xcode project needed):

```bash
git clone https://github.com/navidreko/Transcri.git
cd Transcri
bash Scripts/build-app.sh release
```

The built `.app` bundle will be created at `build/MiniWhisper.app` (display name **Transcri**).

---

## License

MIT License — Copyright © 2026 **NAVID**. All rights reserved. See [LICENSE](LICENSE).
