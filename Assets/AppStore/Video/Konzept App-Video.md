# Konzept: FITgap App-Video (App Store und YouTube)

Stand: 2. Dezember 2026, App-Version 0.4.1. Funktionsumfang laut [README](../../../README.md#features).

## Ziel und Kernaussage

In unter einer Minute verstehen, was FITgap macht und warum es besser ist als eine Zusammenfassung:

> **Deine Fahrten von Wahoo, Zwift & Co. – vollständig in Apple Health. Ohne Duplikate.**

Hauptargumente in dieser Reihenfolge (wie die Store-Texte): vollständiger Export nach Apple Health → keine doppelten Trainings → viele Quellen → Details mit Karte → Jahresstatistik → kostenlos testen, Einmalkauf.

## Formate

Ein Hochformat-Master, daraus drei Ausgaben:

| Ausgabe | Länge | Format | Besonderheiten |
|---|---|---|---|
| **YouTube Short** | ca. 55 s | 1080 × 1920, 9:16 | Musik, Endkarte mit Logo und „Im App Store“ |
| **App-Store-Vorschau** | 28–30 s (Apple-Grenze: 15–30 s) | 886 × 1920, 30 fps | nur App-Aufnahmen mit Texteinblendungen, keine Endkarte, kein Logo-Intro, keine Hände/Geräte |
| **YouTube 16:9** (optional) | wie Short | 1920 × 1080 | Hochformat-Aufnahme mittig, Texte links/rechts auf dem blauen Marken-Verlauf |

- Je Sprache eine Fassung: Deutsch und Englisch (App-Oberfläche und Texteinblendungen in derselben Sprache).
- App-Store-Vorschauen laufen stumm an: Die Aussage muss allein über Bild und Text funktionieren. Deshalb **keine Sprecherstimme**, nur Texteinblendungen und Musik.
- iPhone Duo: eigene Vorschau als Phase 2 (aufgeklappt, Liste und Details nebeneinander). Zulässige Videogröße für den Duo-Slot vorher im Upload-Dialog von App Store Connect ablesen.
- Vorschaubild (Poster Frame) der App-Store-Fassung: Aktivitätsdetails mit farbiger Routenkarte.

## Storyboard – Langfassung (ca. 55 s)

| Zeit | Bild (echte App-Aufnahme) | Texteinblendung DE | Texteinblendung EN |
|---|---|---|---|
| 0–4 s | Liste mit Routenvorschauen, sanft scrollend | **Deine Fahrten. Vollständig in Apple Health.** | **Your rides. Complete in Apple Health.** |
| 4–11 s | „Konten“: Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu; zurück zur Liste, Herunterziehen, neue Aktivitäten erscheinen | Original-FIT-Dateien von Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox und intervals.icu | Original FIT files from Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox and intervals.icu |
| 11–16 s | FIT-Datei aus der Dateien-App öffnen, sie erscheint in der Liste | Oder jede FIT-Datei importieren | Or import any FIT file |
| 16–25 s | Details: farbige Routenkarte, Kennzahlen scrollen, Karte im Vollbild, Fotos an der Route | Jede Kennzahl, jede Runde, die ganze Route | Every metric, every lap, the whole route |
| 25–33 s | „Export nach Apple Health“ antippen, Status wechselt auf gesichert | Herzfrequenz, Leistung, Trittfrequenz – als komplette Zeitreihe | Heart rate, power, cadence – the full time series |
| 33–40 s | Aktivität, die bereits in Health liegt: wird übersprungen; Details listen die weiteren Kopien | Keine doppelten Trainings | No duplicate workouts |
| 40–49 s | Tab „Statistik“: animierte Jahreskurve, Jahresziel mit Prognose, Aktivitätskalender | Dein Jahr auf einen Blick | Your year at a glance |
| 49–55 s | Endkarte (nur YouTube): Logo, App-Store-Badge | Kostenlos testen: 10 Aktivitäten. Danach Einmalkauf, kein Abo. | Try free: 10 activities. Then a one-time purchase, no subscription. |

## Storyboard – App-Store-Fassung (≤ 30 s)

| Zeit | Bild | Text DE | Text EN |
|---|---|---|---|
| 0–3 s | Liste mit Routen | Deine Fahrten. Vollständig in Apple Health. | Your rides. Complete in Apple Health. |
| 3–8 s | Konten, Abgleich | Von Wahoo, Zwift, Dropbox und mehr | From Wahoo, Zwift, Dropbox and more |
| 8–15 s | Details mit Karte | Jede Kennzahl, jede Runde, die ganze Route | Every metric, every lap, the whole route |
| 15–22 s | Export nach Apple Health | Komplett nach Apple Health | Complete in Apple Health |
| 22–26 s | Übersprungenes Duplikat | Keine doppelten Trainings | No duplicate workouts |
| 26–30 s | Statistik-Animation | Kostenlos testen, ohne Abo | Try free, no subscription |

## Gestaltung

- Texte im Stil der vorhandenen Vorschaubilder: blauer Marken-Verlauf, Schrift und Farben aus [`preview-source.html`](../../Brand/preview-source.html); Einblendung oben, App-Aufnahme darunter, ruhige Überblendungen (0,3 s), kein Zoom-Gewackel.
- Hell-Modus als Standard; eine kurze Dunkel-Szene ist möglich, aber nicht nötig.
- Anbieternamen nur als Text wie in der App, keine fremden Logos.
- Musik: ruhiger, lizenzfreier Track, der ausdrücklich für App Store **und** YouTube genutzt werden darf (z. B. Soundtracks aus iMovie/GarageBand, kostenlos). Lautstärke so, dass das Video auch ohne Ton funktioniert.

## Aufnahme und Produktion

1. **Aufnahme** im iOS-Simulator (iPhone 17 Pro, Standardschriftgröße, Statusleiste 9:41 mit vollem Akku per `xcrun simctl status_bar`) mit `xcrun simctl io … recordVideo`, je Szene ein Clip, Deutsch und Englisch getrennt.
2. **Texteinblendungen** als HTML-Vorlage (aus `preview-source.html` abgeleitet), gerendert mit headless Chrome wie bei den Vorschaubildern.
3. **Schnitt** reproduzierbar per Skript mit `ffmpeg` (kostenlos, per Homebrew; derzeit nicht installiert). Ergebnis: alle Fassungen aus denselben Clips, erneut erzeugbar bei Oberflächenänderungen.
4. **Ablage** der fertigen Videos im Release-Ordner der Version, mit der sie hochgeladen werden: `Releases/<Version>/Video/`.
5. Upload nach App Store Connect und YouTube durch dich.

## Offene Entscheidung: Daten im Video

Der Demo-Modus hat nur drei synthetische Fahrten. Das reicht für Liste, Details und Health-Export, aber nicht für eine überzeugende Jahresstatistik und nicht für die Duplikat-Szene.

- **A (empfohlen):** Demo-Daten nur für Aufnahmen erweitern (Startargument, z. B. ein Jahr synthetischer Fahrten mit Routen und einer doppelten Aktivität). Keine persönlichen Daten, reproduzierbar im Simulator. Kleine Codeänderung, im normalen Demo-Modus unverändert.
- **B:** Aufnahme auf deinem iPhone mit echten Daten. Echter, aber Routen zeigen Wohnort und Gewohnheiten; nicht im Simulator wiederholbar.

## Kosten

Keine, wenn Musik aus iMovie/GarageBand oder der YouTube-Audio-Mediathek (Lizenz für App Store prüfen) und `ffmpeg` genutzt werden. Kostenpflichtig wären nur Kaufmusik, ein Sprecher oder Schnittsoftware wie Final Cut Pro – alles nicht nötig.
