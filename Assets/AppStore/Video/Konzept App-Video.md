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
| **YouTube Short** | ca. 50 s | 1080 × 1920, 9:16 | gezeichneter Einstieg, Musik, Endkarte mit Logo und „Im App Store“ |
| **App-Store-Vorschau** | 28–30 s (Apple-Grenze: 15–30 s) | 886 × 1920, 30 fps | nur App-Aufnahmen mit Texteinblendungen (Review-Richtlinie 2.3.4), kein gezeichneter Einstieg, keine Endkarte, keine Hände/Geräte |
| **YouTube 16:9** (optional) | wie Short | 1920 × 1080 | Hochformat-Aufnahme mittig, Texte links/rechts auf dem blauen Marken-Verlauf |

- Je Sprache eine Fassung: Deutsch und Englisch (App-Oberfläche und Texteinblendungen in derselben Sprache).
- App-Store-Vorschauen laufen stumm an: Die Aussage muss allein über Bild und Text funktionieren. Deshalb **keine Sprecherstimme**, nur Texteinblendungen und Musik.
- iPhone Duo: eigene Vorschau als Phase 2 (aufgeklappt, Liste und Details nebeneinander). Zulässige Videogröße für den Duo-Slot vorher im Upload-Dialog von App Store Connect ablesen.
- Vorschaubild (Poster Frame) der App-Store-Fassung: Aktivitätsdetails mit farbiger Routenkarte.

## Storyboard – Langfassung (ca. 50 s, nur YouTube)

Szenenfolge und Abschnitte der Aufnahmen stehen in [`scripts/video/cut.py`](../../../scripts/video/cut.py) (`SCENES`, `TEXT`).

| Zeit | Bild | Texteinblendung DE | Texteinblendung EN |
|---|---|---|---|
| 0–5 s | **Gezeichnet:** Anbieter links, Apple Health rechts, dazwischen nur eine gestrichelte „Zusammenfassung“; dann schließt eine FIT-Datei die Lücke, Messreihen fließen hinüber | Viele Apps übertragen nur eine Zusammenfassung. / FITgap schließt die Lücke. | Many apps only transfer a summary. / FITgap closes the gap. |
| 5–10 s | Liste mit Routenvorschauen, scrollend | Deine Fahrten. Vollständig in Apple Health. | Your rides. Complete in Apple Health. |
| 10–14 s | Filter › Datenquelle: Zwift, Wahoo, Hammerhead, Dropbox, intervals.icu | Alle Quellen an einem Ort | All sources in one place |
| 14–19 s | FIT-Datei aus der Dateien-App öffnen, sie erscheint oben in der Liste | Oder jede FIT-Datei importieren | Or import any FIT file |
| 19–27 s | Stelvio-Details mit Fotos, Karte im Vollbild mit Foto-Vorschauen, Satellit, Foto öffnen | Die ganze Route – mit deinen Fotos | The whole route – with your photos |
| 27–32 s | Kennzahlen scrollen, „In Health sichern“ → gesichert | Komplett nach Apple Health | Complete in Apple Health |
| 32–35 s | „Weitere Quellen“: dieselbe Fahrt auch von Dropbox | Keine doppelten Trainings | No duplicate workouts |
| 35–44 s | Statistik › Radfahren: Ziel erreicht, Jahresverlauf gegen Vorjahr, Monate, Aktivitätskalender | Dein Jahr auf einen Blick | Your year at a glance |
| 44–50 s | Endkarte: Logo, „Im App Store“, Routen-Hinweis OpenStreetMap | Kostenlos testen: 10 Aktivitäten. Danach Einmalkauf, kein Abo. | Try free: 10 activities. Then a one-time purchase, no subscription. |

Der gezeichnete Einstieg erklärt den Namen: die Lücke zwischen Anbieter und Apple Health. Er verwendet eigene schlichte Formen im Markenstil (blauer Verlauf, Farben der Routenkarte für die Messreihen), keine Apple- oder Anbieterlogos und keine nachgezeichnete App-Oberfläche. Die Kurzaussage „nur eine Zusammenfassung“ beschreibt andere Apps allgemein, ohne einen Anbieter zu nennen.

## Storyboard – App-Store-Fassung (ca. 27 s)

Dieselben Szenen gekürzt, ohne Einstieg und Endkarte; die letzte Einblendung lautet „Dein Jahr auf einen Blick – Kostenlos testen, danach Einmalkauf, kein Abo“.

## Gestaltung

- Texte im Stil der vorhandenen Vorschaubilder: blauer Marken-Verlauf, Schrift und Farben aus [`preview-source.html`](../../Brand/preview-source.html); Einblendung oben, App-Aufnahme darunter, ruhige Überblendungen (0,3 s), kein Zoom-Gewackel.
- Hell-Modus als Standard; eine kurze Dunkel-Szene ist möglich, aber nicht nötig.
- Anbieternamen nur als Text wie in der App, keine fremden Logos.
- Musik: ruhiger, lizenzfreier Track, der ausdrücklich für App Store **und** YouTube genutzt werden darf (z. B. Soundtracks aus iMovie/GarageBand, kostenlos). Lautstärke so, dass das Video auch ohne Ton funktioniert.

## Aufnahme und Produktion

Alle Schritte sind Skripte in [`scripts/video/`](../../../scripts/video/); Zwischenstände liegen in `.local/video/` (nicht eingecheckt).

1. **Daten:** ausschließlich synthetische Fahrten, keine persönlichen Daten. [`rides.py`](../../../scripts/video/rides.py) legt Orte, Daten und Quellen fest (15 Fahrten weltweit, Vorjahresfahrten, ein Duplikat über Dropbox, eine Importdatei, Zwift-Fahrten in Watopia); [`fetch-routes.py`](../../../scripts/video/fetch-routes.py) holt die Straßenführung per OpenStreetMap-Routing (OSRM), [`generate-library.py`](../../../scripts/video/generate-library.py) schreibt daraus FIT-Dateien und die App-Bibliothek. Routen © OpenStreetMap-Mitwirkende (ODbL); der Hinweis steht in den Karten-Szenen und auf der Endkarte.
2. **Fotos:** frei nutzbare Unsplash-Bilder (Unsplash-Lizenz), [`make-photos.py`](../../../scripts/video/make-photos.py) gibt ihnen Aufnahmezeit und Ort der jeweiligen Fahrt.
3. **Simulator:** [`seed-simulator.sh`](../../../scripts/video/seed-simulator.sh) `de|en` richtet ein eigenes Gerät ein (Sprache, Statusleiste 9:41, App, Bibliothek, Importdatei, Fotos); Health-Zugriff einmal in der App erlauben. [`record.sh`](../../../scripts/video/record.sh) nimmt je Szene einen Clip auf.
4. **Schnitt:** [`cut.py`](../../../scripts/video/cut.py) `de|en` rendert Hintergrund, Einblendungen, Einstieg und Endkarte aus [`overlay.html`](../../../scripts/video/overlay.html) mit headless Chrome und schneidet mit `ffmpeg` beide Fassungen (H.264, 30 fps, stille AAC-Stereospur bis zur Musikwahl). Nach einer neuen Aufnahme die Abschnittszeiten in `SCENES` anpassen.
5. **Ablage** der fertigen Videos im Release-Ordner der Version, mit der sie hochgeladen werden: `Releases/<Version>/Video/`.
6. Upload nach App Store Connect und YouTube durch dich.

## Kosten

Keine, wenn Musik aus iMovie/GarageBand oder der YouTube-Audio-Mediathek (Lizenz für App Store prüfen) und `ffmpeg` genutzt werden. Kostenpflichtig wären nur Kaufmusik, ein Sprecher oder Schnittsoftware wie Final Cut Pro – alles nicht nötig.
