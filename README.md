<p align="center">
  <img src=".github/app-icon.png" alt="Transcri App Icon" width="118" height="118">
</p>

<h1 align="center">Transcri</h1>

<p align="center">
  <strong>Forget Wispr Flow &amp; paid dictation apps. Everything you need is right here — free, local, and 100% open source.</strong><br>
  Turn your Mac's useless <strong>F5 Dictation key</strong> into an instant, real-time AI voice engine powered by <strong>Parakeet v3</strong>, a voice-reactive <strong>Metal Liquid Orb</strong>, and <strong>Apple Intelligence</strong>.
</p>

<p align="center">
  <a href="https://github.com/navidreko/Transcri/releases/latest">
    <img src="https://img.shields.io/github/v/release/navidreko/Transcri?style=for-the-badge&color=F28FC7&labelColor=18142C" alt="Latest Release">
  </a>
  <img src="https://img.shields.io/badge/Free_%26_Open_Source-MIT-FF7890?style=for-the-badge&labelColor=18142C" alt="Free & Open Source">
  <img src="https://img.shields.io/badge/100%25_On--Device-Zero_Cloud-D657D1?style=for-the-badge&labelColor=18142C" alt="100% On-Device">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-7B53FF?style=for-the-badge&labelColor=18142C" alt="macOS 14.0+">
  <img src="https://img.shields.io/badge/Apple_Silicon-Native-ffffff?style=for-the-badge&labelColor=18142C" alt="Apple Silicon">
</p>

<p align="center">
  <a href="https://github.com/navidreko/Transcri/releases/latest/download/Transcri-0.3.1.zip"><strong>⬇ Download Transcri v0.3.1 for macOS (Free)</strong></a>
  ·
  <a href="#stop-paying-for-voice-to-text">Why Transcri?</a>
  ·
  <a href="#whats-inside">Features</a>
  ·
  <a href="#quick-start">Quick Start</a>
  ·
  <a href="#build-from-source">Build from Source</a>
</p>

<p align="center">
  <img src=".github/demo.gif" alt="Press Mac F5 Mic Key → Live Parakeet v3 Transcription → Apple Intelligence Email Formatting → Auto-Paste" width="100%">
</p>

<p align="center">
  <sub><strong>Press your Mac's built-in F5 Microphone key</strong> → real-time speech recognition with the Metal Liquid Orb → optional Apple Intelligence / local LLM formatting → pasted straight into any app.</sub>
</p>

---

## Stop Paying for Voice-to-Text

Apple's built-in macOS Dictation is slow, inaccurate, and pops up an annoying dialog every time you touch the microphone key. Paid tools like **Wispr Flow** charge monthly subscriptions and send your voice to the cloud.

**Transcri replaces both — forever, for free, and completely on your Mac.**

| | **Transcri** | **Wispr Flow / Paid Apps** | **macOS Dictation** |
| :--- | :---: | :---: | :---: |
| **Price** | **Free forever (MIT)** | \$12–\$15 / month | Free |
| **100% On-Device Privacy** | **Yes** (Neural Engine + Apple Intelligence) | Cloud servers | Partial |
| **No Account / No Limits** | **Yes** | Account & word limits | Yes |
| **Blazing-Fast Parakeet v3 (25 Languages)** | **~110× real-time** | Cloud latency | Slow |
| **Replaces Hardware F5 Mic Key** | **Yes** (HID-level, zero popup) | Yes | Built-in |
| **Live Transcription HUD** | **Metal Liquid Glass Orb** | Floating bar | Basic |
| **AI Modes (Clean Up, Email, Bullets, Custom)** | **Yes** (drag & drop + live test) | Yes | No |
| **Bring Your Own Model (Apple AI / Ollama / OpenAI)** | **Yes** | Locked-in | No |

---

## Liquid Glass Studio, Built for macOS

<p align="center">
  <img src=".github/showcase-hero.png" alt="Transcri Liquid Glass Settings, Live HUD, and Menu Bar Popover" width="100%">
</p>

---

## What's Inside

- **Replaces macOS Dictation at Hardware Level:** Intercepts your Mac's dedicated **F5 Microphone key** (`0xC000000CF → F18`) via `hidutil` while Transcri runs — no *"Enable Dictation?"* popup, ever. Restores cleanly when you quit.
- **Super-Fast Real-Time Speech Recognition (Parakeet v3):** Runs `parakeet-tdt-0.6b-v3-coreml` natively on the Apple Neural Engine across **25 European languages (English, German, French, Spanish, …)** with live text streaming and silence gating.
- **Voice-Reactive Metal Liquid Orb:** Custom 60 fps Metal shader HUD anchored top-center that dances to 3 live frequency bands (`low` / `mid` / `high`) and expands downward as your sentence grows.
- **AI Modes (Clean Up, Email, Bullet Points & Custom):** Speak naturally and let **Apple Intelligence (On-Device, macOS 26+)**, local **Ollama** models (1-click download for `Gemma 3 1B`, `Qwen 2.5 1.5B`, `Llama 3.2 1B/3B`, `Gemma 3 4B`), or any OpenAI-compatible API format your words automatically.
- **Always-Open Menu Bar History:** Click the Transcri icon in your status bar for instant Mode switching and a horizontally scrollable History carousel with 1-click copy and re-transcription.
- **Optional Whisper Large v3 Turbo:** Switch anytime in Settings to local `whisper.cpp` (`ggml-large-v3-turbo-q5_0` + Silero VAD).

---

## Quick Start

1. **[Download `Transcri-0.3.1.zip`](https://github.com/navidreko/Transcri/releases/latest/download/Transcri-0.3.1.zip)** and unzip it.
2. Drag **`App/Transcri.app`** into your **`/Applications`** folder.
3. Launch **Transcri** *(first launch for ad-hoc signed builds: right-click → **Open**, or run `xattr -dr com.apple.quarantine /Applications/Transcri.app`)*.
4. Follow the **Welcome Screen** to grant **Microphone**, **Accessibility**, and **Input Monitoring**.
5. Hit the **Mac Microphone key (F5)**, speak, and watch your words appear — press **`Esc`** anytime to cancel.

---

## Build from Source

Requires **macOS 14.0+** and **Swift 6.0+** (Swift Package Manager — no Xcode project required):

```bash
git clone https://github.com/navidreko/Transcri.git
cd Transcri
bash Scripts/build-app.sh release
```

The built `.app` bundle will be created at `build/MiniWhisper.app` (display name **Transcri**).

---

## License

MIT License — Copyright © 2026 **NAVID**. All rights reserved. See [LICENSE](LICENSE).
