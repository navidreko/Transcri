<p align="center">
  <img src=".github/app-icon.png" alt="Transcri App Icon" width="128" height="128">
</p>

<h1 align="center">Transcri</h1>

<p align="center">
  <strong>On-device macOS voice-to-text in Liquid Glass — built to replace macOS Dictation.</strong><br>
  Powered by <strong>Parakeet v3</strong> on Apple Neural Engine, a voice-reactive <strong>Metal Liquid Orb</strong>, and <strong>Apple Intelligence / Local AI Modes</strong>.
</p>

<p align="center">
  <a href="https://github.com/navidreko/Transcri/releases/latest">
    <img src="https://img.shields.io/github/v/release/navidreko/Transcri?style=for-the-badge&color=F28FC7&labelColor=18142C" alt="Latest Release">
  </a>
  <img src="https://img.shields.io/badge/macOS-14.0%2B-D657D1?style=for-the-badge&labelColor=18142C" alt="macOS 14.0+">
  <img src="https://img.shields.io/badge/Swift-6.0-FF7890?style=for-the-badge&labelColor=18142C" alt="Swift 6.0">
  <img src="https://img.shields.io/badge/Apple_Silicon-Native-7B53FF?style=for-the-badge&labelColor=18142C" alt="Apple Silicon">
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-ffffff?style=for-the-badge&labelColor=18142C" alt="MIT License">
  </a>
</p>

<p align="center">
  <a href="https://github.com/navidreko/Transcri/releases/latest/download/Transcri-0.3.1.zip"><strong>Download Transcri v0.3.1 (.zip)</strong></a>
  ·
  <a href="#features">Features</a>
  ·
  <a href="#quick-start">Quick Start</a>
  ·
  <a href="#ai-modes">AI Modes</a>
  ·
  <a href="#build-from-source">Build from Source</a>
</p>

---

## Why Transcri?

macOS's built-in dictation is slow, rigid, and gets in the way. **Transcri** takes over your **Mac Microphone key (F5)** cleanly at the HID level, listens with a live **Metal Liquid Glass Orb** at the top of your screen, transcribes 100% locally in **25 European languages (German, English, …)**, optionally formats your speech into clean prose, emails, or bullet points, and pastes straight into whatever app you're typing in.

---

## Features

| Feature | Description |
| :--- | :--- |
| **Native Mac Mic Key (F5)** | Intercepts the hardware Dictation key via `hidutil` (`0xC000000CF → F18`) so the macOS *"Enable Dictation?"* popup never appears — cleanly restored on quit. |
| **Parakeet v3 + Live Preview** | Runs `parakeet-tdt-0.6b-v3-coreml` on the Apple Neural Engine (~110× real-time) across 25 European languages with full-context live text & silence gating. |
| **Voice-Reactive Metal Orb** | Custom 60 fps Metal shader HUD anchored top-center that reacts to 3 live voice frequency bands (`low` / `mid` / `high`) and expands smoothly downward as you speak. |
| **AI Modes (Wispr-Flow Style)** | Transform raw dictation into **Clean Up**, **Email**, **Bullet Points**, or your own custom drag-and-drop modes — with a built-in Live Preview tester. |
| **Apple Intelligence Built-In** | Uses macOS 26's on-device `FoundationModels` out of the box — zero downloads, zero API keys, 100% private. Also supports **Ollama** (1-click small model downloads) & any OpenAI-compatible endpoint. |
| **Liquid Glass Studio UI** | Translucent macOS Liquid Glass Welcome screen, Settings app, compact menu bar popover with an always-open horizontal history carousel, and clipboard-preserving auto-paste. |
| **Whisper Large v3 Turbo** | Optional local `whisper.cpp` backend (`ggml-large-v3-turbo-q5_0` + Silero VAD) switchable anytime in Settings. |

---

## Quick Start

1. **[Download `Transcri-0.3.1.zip`](https://github.com/navidreko/Transcri/releases/latest/download/Transcri-0.3.1.zip)** and unzip it.
2. Drag **`App/Transcri.app`** into your **`/Applications`** folder.
3. Launch **Transcri** *(first launch for ad-hoc signed builds: right-click → **Open**, or run `xattr -dr com.apple.quarantine /Applications/Transcri.app`)*.
4. Follow the **Welcome Screen** to grant:
   - **Microphone** — to record audio
   - **Accessibility** & **Input Monitoring** — for global hotkeys & the Mac Mic (F5) key
5. Press the **Mac Microphone key (F5)** to start speaking, press again to paste — or press **`Esc`** to cancel.

---

## AI Modes

Switch modes directly from the menu bar popover or customize every prompt in **Settings → Modes** (supports drag-and-drop reordering):

- **Raw** — pure, untouched voice transcription
- **Clean Up** — fixes punctuation, capitalization, and filler words while preserving your exact wording
- **Email** — rewrites spoken notes into a polite, concise email body in the same language
- **Bullet Points** — turns rambling thoughts into crisp single-line bullets
- **Custom Modes** — create unlimited prompts for Slack, code comments, tickets, or translations

### Supported LLM Backends
- **Apple Intelligence (Default on macOS 26+):** Instant, on-device `FoundationModels` — no setup needed.
- **Local Small Models (Ollama):** 1-click download & progress tracking for `Gemma 3 1B`, `Qwen 2.5 1.5B`, `Llama 3.2 1B/3B`, and `Gemma 3 4B`.
- **Custom Endpoint:** Works with OpenAI, Groq, OpenRouter, LM Studio, or any `/v1/chat/completions` endpoint.

---

## Build from Source

Requires **macOS 14.0+** and **Swift 6.0+** (CLI-only, Swift Package Manager — no Xcode project required):

```bash
git clone https://github.com/navidreko/Transcri.git
cd Transcri
bash Scripts/build-app.sh release
```

The built `.app` bundle will be created at `build/MiniWhisper.app` (display name **Transcri**).

---

## License

MIT License — Copyright © 2026 **NAVID**. All rights reserved. See [LICENSE](LICENSE).
