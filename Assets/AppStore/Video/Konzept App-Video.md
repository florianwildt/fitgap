# Konzept: FITgap App-Video (App Store und YouTube)

Stand: 2. Dezember 2026, App-Version 0.4.1. Funktionsumfang laut [README](../../../README.md#features).

## Ziel und Kernaussage

In unter einer Minute verstehen, was FITgap macht und warum es besser ist als eine Zusammenfassung:

> **Deine Fahrten von Wahoo, Zwift & Co. – vollständig in Apple Health. Ohne Duplikate.**

Hauptargumente in dieser Reihenfolge (wie die Store-Texte): vollständiger Export nach Apple Health → viele Quellen → Details mit Karte → Jahresstatistik → kostenlos testen, Einmalkauf.

## Formate

Ein Hochformat-Master, daraus drei Ausgaben:

| Ausgabe | Länge | Format | Besonderheiten |
|---|---|---|---|
| **YouTube Short** | ca. 64 s | 1080 × 1920, 9:16 | gezeichneter Einstieg, Musik, Endkarte mit Logo und „Im App Store“ |
| **App-Store-Vorschau** | ca. 27 s (Apple-Grenze: 15–30 s) | 886 × 1920, 30 fps | nur App-Aufnahmen mit Texteinblendungen (Review-Richtlinie 2.3.4), kein gezeichneter Einstieg, keine Endkarte, keine Hände/Geräte |
| **YouTube 16:9** (optional) | wie Short | 1920 × 1080 | Hochformat-Aufnahme mittig, Texte links/rechts auf dem blauen Marken-Verlauf |

- Je Sprache eine Fassung: Deutsch und Englisch (App-Oberfläche und Texteinblendungen in derselben Sprache).
- App-Store-Vorschauen laufen stumm an: Die Aussage muss allein über Bild und Text funktionieren. Deshalb **keine Sprecherstimme**, nur Texteinblendungen und Musik.
- iPhone Duo: eigene Vorschau als Phase 2 (aufgeklappt, Liste und Details nebeneinander). Zulässige Videogröße für den Duo-Slot vorher im Upload-Dialog von App Store Connect ablesen.
- Vorschaubild (Poster Frame) der App-Store-Fassung: Aktivitätsdetails mit farbiger Routenkarte.

## Storyboard – Langfassung (ca. 64 s, nur YouTube)

Szenenfolge und Abschnitte der Aufnahmen stehen in [`scripts/video/cut.py`](../../../scripts/video/cut.py) (`SCENES`, `TEXT`).

| Zeit | Bild | Texteinblendung DE | Texteinblendung EN |
|---|---|---|---|
| 0–11 s | **Animiert:** Anbieter gleiten herein, Apple Health springt auf, Linien zeichnen sich; über die gestrichelte Lücke wandert nur ein Punkt („Zusammenfassung“); dann springt eine FIT-Datei in die Lücke, farbige Messreihen fließen hinüber, Apple Health pulsiert | Lückenhafte Übertragung nach Apple Health / Lückenlose Übertragung mit FITgap | Incomplete transfer to Apple Health / Complete transfer with FITgap |
| 11–14 s | Liste mit Routenvorschauen, scrollend | Alle Fahrten an einem Ort – Jede Fahrt mit ihrer Strecke | All your rides in one place – Every ride with its route |
| 14–18 s | Filter › Datenquelle: Zwift, Wahoo, Hammerhead, Dropbox, intervals.icu | Direkter Abruf beim Anbieter – Wahoo, Zwift, Hammerhead, Dropbox und intervals.icu | Direct download from your provider – Wahoo, Zwift, Hammerhead, Dropbox and intervals.icu |
| 18–24 s | Stelvio-Details mit Fotos, Karte im Vollbild mit Foto-Vorschauen | Fotos von unterwegs direkt auf der Strecke – Automatische Zuordnung anhand der Aufnahmezeit | Photos from the road, right on the route – Matched automatically by capture time |
| 24–35 s | Kartentyp Satellit, Foto öffnen, zum nächsten Foto blättern | Vollbildkarte mit Satellitenansicht – Fotos per Tipp in voller Größe | Full-screen map with satellite view – Photos full size with a tap |
| 35–40 s | Kennzahlen scrollen, „In Health sichern“ → gesichert | Vollständige Sicherung in Apple Health – Herzfrequenz, Leistung, Trittfrequenz, Runden und Route | Complete backup in Apple Health – Heart rate, power, cadence, laps and route |
| 40–59 s | Statistik › Radfahren: Ziel erreicht, Jahresverlauf gegen Vorjahr, Monate, Aktivitätskalender, alle Bestwerte (Bildausschnitt fährt zum unteren Bildschirmrand) | Dein Jahr im Überblick – Jahresziel, Vorjahresvergleich, Aktivitätskalender und Bestwerte | Your year at a glance – Yearly goal, comparison with last year, activity calendar and records |
| 59–64 s | Endkarte: Logo, „Im App Store“, Routen-Hinweis OpenStreetMap | Kostenloser Test mit 10 Aktivitäten. Danach Einmalkauf ohne Abo. | Free trial with 10 activities. Then a one-time purchase without subscription. |

Nach dem Intro gleicher Ablauf wie die App-Store-Fassung, mit mehr Zeit für Fotos und Statistik. Texteinblendungen im Nominalstil (Schlagzeile und Unterzeile ohne Verben). Jede Szene hält Anfang und Ende lang genug, um die Einblendung zu lesen.

Der gezeichnete Einstieg erklärt den Namen: die Lücke zwischen Anbieter und Apple Health. Er verwendet eigene schlichte Formen im Markenstil (blauer Verlauf, Farben der Routenkarte für die Messreihen), keine Apple- oder Anbieterlogos und keine nachgezeichnete App-Oberfläche. Die Kurzaussage „nur eine Zusammenfassung“ beschreibt andere Apps allgemein, ohne einen Anbieter zu nennen.

## Storyboard – App-Store-Fassung (ca. 27 s)

Liste, Datenquellen, Fotos, Apple Health und Statistik gekürzt, ohne Einstieg, Import, Satellitenkarte und Endkarte; die letzte Einblendung lautet „Dein Jahr im Überblick – Kostenloser Test, danach Einmalkauf ohne Abo“.

## Gestaltung

- Texte im Stil der vorhandenen Vorschaubilder: blauer Marken-Verlauf, Schrift und Farben aus [`preview-source.html`](../../Brand/preview-source.html); Einblendung oben, App-Aufnahme darunter, ruhige Überblendungen (0,4 s), kein Zoom-Gewackel.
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

## Offene Punkte

- **Statistik-Scroll am Ende der YouTube-Fassung glätten** (zurückgestellt, bis wieder mehr Nutzungskontingent für Claude da ist): Der Übergang zu den Bestwerten ruckelt, stoppt kurz und federt hoch und runter. Ursachen: harter Schnitt von `07-statistik` (bis 25,0 s) auf die Fortsetzung `07b-bestwerte`, Nachfedern am Seitenende in `07b`, danach der Kameraschwenk. Lösung: Statistik in einer Aufnahme mit einem durchgehenden, langsamen Scroll bis zu den Bestwerten neu aufnehmen, vor dem Seitenende anhalten (kein Nachfedern), in `SCENES` ohne Schnitt übernehmen und den Schwenk nur bei Bedarf weich anschließen.
- Musik auswählen (Tonspur ist noch stumm).
- Englische Fassung nach Freigabe der deutschen aufnehmen und schneiden.

## Kosten

Keine, wenn Musik aus iMovie/GarageBand oder der YouTube-Audio-Mediathek (Lizenz für App Store prüfen) und `ffmpeg` genutzt werden. Kostenpflichtig wären nur Kaufmusik, ein Sprecher oder Schnittsoftware wie Final Cut Pro – alles nicht nötig.
