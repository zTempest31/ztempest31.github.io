# THUNDERBORN · Godot 4 Edition

Dieses Paket enthält die vollständige native **Godot 4.3+** Projektstruktur für **THUNDERBORN — The Forgotten Goddess**, vorbereitet für den direkten Android-APK-Build über GitHub Actions oder den Godot Editor.

## Enthaltene Struktur
- `project.godot` — Portrait-Setup (540×960), Mobile/GL-Compatibility-Renderer, Autoloads (`GameState`, `AudioManager`)
- `scenes/Main.tscn` & `scripts/Main.gd` — Komplette Mobile-UI mit Kampf, Relikten & Erweckung (`★1–★5`), Lounge & Gemach, Business, Prestige (`Götter-Ära`), Offline-Bericht und JSON-Save-Import/Export
- `scripts/GameState.gd` — Kampf-Loop, Upgrades + Spiegelscherben-Veredelung, Blitzfähigkeiten, Göttliche Entladung (5 Stacks + Schwarzer Fokus), Siegel-Täuschung, Götterfurcht, Erinnerungsbaum, Smart-Farm & Offline-Fortschritt (`user://thunderborn_save.json`)
- `scripts/ArenaFX.gd` — Native 2D-Kampfbühne mit Echtzeit-Blitzen, Schwerthieben, Koloss-Siegeln und schwebenden Schadenszahlen
- `scripts/AudioManager.gd` — Dynamischer Soundtrack-Player pro Tab (`OST/`) + Soundeffekte
- `export_presets.cfg` & `.github/workflows/build-godot-apk.yml` — Fertige Android-Export-Konfiguration (`com.ztempest.thunderborn`) für den automatischen APK-Build

## So übernimmst du deine Bilder & Musik
Lege deine bestehenden Asset-Ordner einfach direkt neben `project.godot` in dasselbe Repository-Hauptverzeichnis:
- `ARTS/` (`Vaelith.png`, `VaelithAlt.png` bis `VaelithAlt4.png`)
- `CASUAL/` (`VaeCasu1-5.png`, `VaeBath1-3.png`, `VaeTowel1-3.png`, `VaeTea1-3.png`)
- `BAD/` (`VaePriv1-3.png`, `VaeSolo1-3.png`, `VaeToy1-3.png`, `VaeMirror1-3.png`, `VaeBathNsfw1-2.png`)
- `BUSINESS/` (`VaeSuit1-5.png`, `VaeEstate1-5.png`, `VaeCartel1-3.png`, `VaeDom1-3.png`)
- `OFFLINE/` (`VaeOff1-5.png`)
- `OST/` (`ost.mp3`, `Phonk.mp3`, `ost2.mp3`, `ost3.mp3`, `Phonkcalm.mp3`, `Lounge.mp3`, `TG1.mp3`, `TG2.mp3`, `TG3.mp3`)
- `app-icon.png`
