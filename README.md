# Transcri

Eine schnelle, lokale macOS-Menüleisten-App für Sprache-zu-Text im Liquid-Glass-Design – mit **Parakeet v3** (25 Sprachen inkl. Deutsch & Englisch direkt auf der Apple Neural Engine), **Live-Transkription**, **Metal Liquid Orb HUD** und **AI Modes** (Apple Intelligence, Ollama oder OpenAI-kompatibel).

---

## Inhalt dieses Pakets

- **`App/Transcri.app`** – Fertig gebaute macOS-App (Release-Build für Apple Silicon, macOS 14+, Apple Intelligence ab macOS 26).
- **`Source/`** – Kompletter Swift-Quellcode (Swift Package Manager, kein Xcode-Projekt nötig).
- **`README.md`** – Diese Anleitung.

---

## Installation (Fertige App)

1. Ziehe **`App/Transcri.app`** in deinen **`/Applications` (Programme)**-Ordner.
2. Beim ersten Start (da die App lokal ad-hoc signiert ist):
   - Rechtsklick auf `Transcri.app` → **Öffnen** (oder falls macOS blockiert: **Systemeinstellungen → Datenschutz & Sicherheit → Dennoch öffnen**, alternativ im Terminal: `xattr -dr com.apple.quarantine /Applications/Transcri.app`).
3. Im **Welcome-Screen** einmalig die Berechtigungen freigeben:
   - **Mikrofon** (für die Sprachaufnahme)
   - **Bedienungshilfen (Accessibility)** & **Eingabeüberwachung (Input Monitoring)** (für globale Hotkeys & die Mac-Mikrofontaste F5)
4. Klicke auf **Start Dictating** – ab jetzt startet ein Druck auf die **Mac-Mikrofontaste (F5)** direkt Transcri (und ersetzt das macOS-Diktier-Popup). Mit **`Esc`** brichst du eine laufende Aufnahme ab.

---

## Features

- **Parakeet v3 (Standard):** Blitzschnelle, lokale Transkription für 25 europäische Sprachen (inkl. Deutsch & Englisch) inkl. **Live-Text** oben mittig unter der Menüleiste.
- **Whisper Large v3 Turbo (Optional):** In den Settings unter **Models & AI** wählbar (lädt sich automatisch herunter).
- **AI Modes (wie Wispr Flow):** *Raw*, *Clean Up*, *Email*, *Bullet Points* + eigene Custom Modes (per Drag & Drop sortierbar und komplett editierbar in den Settings).
  - **Apple Intelligence (On-Device, macOS 26+):** Direkt eingebaut – kein Download, kein API-Key.
  - **Lokale kleine Modelle (Ollama):** 1-Klick-Download (`Gemma 3 1B`, `Qwen 2.5 1.5B`, `Llama 3.2 1B/3B`, `Gemma 3 4B`) direkt in den Settings.
  - **Custom Endpoint:** Unterstützt auch OpenAI, Groq, OpenRouter oder LM Studio.
- **Horizontale History-Leiste:** Direkt im Menüleisten-Popover zum schnellen Kopieren oder Neu-Transkribieren.

---

## Selbst bauen (Source Code)

Voraussetzungen: **macOS 14.0+**, **Swift 6.0+** (Xcode Command Line Tools).

```bash
cd Source
bash Scripts/build-app.sh release
```

Das fertige Bundle liegt danach unter `Source/build/MiniWhisper.app`.

---

Copyright © 2026 NAVID. All rights reserved.
