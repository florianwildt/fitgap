#!/usr/bin/env python3
"""Erzeugt die Hilfeseiten und die Presseseite der FITgap-Website (docs/).

Deutsch liegt unter docs/<slug>/, Englisch unter docs/<slug>/en/ (wie die
Datenschutzseiten). Danach wird docs/sitemap.xml neu geschrieben.

Aufruf: python3 scripts/site/build-guides.py
"""
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "docs"
BASE = "https://florianwildt.github.io/fitgap/"
STORE = "https://apps.apple.com/app/id6825090575"
GITHUB = "https://github.com/florianwildt/fitgap"
MAIL = "fitgap@florianwildt.de"

UI = {
    "de": dict(
        steps="So geht's", health="Das landet in Apple Health", notes="Gut zu wissen",
        faq="Häufige Fragen", more="Weitere Anleitungen", home="Startseite",
        other="English", privacy="Datenschutz", privacy_path="privacy/", press="Presse",
        badge="appstore-badge-de.svg", badge_alt="Laden im App Store",
        shot="shot-detail-de.png", shot_alt="Aktivitätsdetails in FITgap mit Streckenkarte",
        disclaimer="FITgap ist eine unabhängige App und steht in keiner Verbindung zu Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu, Garmin oder HealthFit.",
    ),
    "en": dict(
        steps="How it works", health="What ends up in Apple Health", notes="Good to know",
        faq="Questions", more="More guides", home="Home",
        other="Deutsch", privacy="Privacy", privacy_path="privacy/en/", press="Press",
        badge="appstore-badge-en.svg", badge_alt="Download on the App Store",
        shot="shot-detail-en.png", shot_alt="Activity details in FITgap with route map",
        disclaimer="FITgap is an independent app and not affiliated with Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu, Garmin or HealthFit.",
    ),
}

INSTALL = {
    "de": ("FITgap installieren", "Kostenlos im App Store. Die ersten 10 Aktivitäten sind mit allen Funktionen frei."),
    "en": ("Install FITgap", "Free on the App Store. Your first 10 activities are free with every feature."),
}
LOAD = {
    "de": ("Laden", "In „Aktivitäten“ die Liste nach unten ziehen. FITgap lädt die Original-FIT-Dateien und speichert sie auf dem iPhone."),
    "en": ("Download", "Pull down the list in “Activities”. FITgap fetches the original FIT files and stores them on your iPhone."),
}
SAVE = {
    "de": ("In Health sichern", "In den Details „In Health sichern“ tippen, mehrere auswählen oder unter „Konten“ „Neue Aktivitäten automatisch sichern“ einschalten. Ältere holst du mit „Alle vergangenen Aktivitäten sichern“ nach."),
    "en": ("Save to Health", "Tap “Save to Health” in the details, select several, or turn on “Save New Activities Automatically” in “Accounts”. Catch up on older ones with “Save All Past Activities”."),
}

HEALTH = {
    "de": [
        "Herzfrequenz, Leistung, Trittfrequenz und Geschwindigkeit als Messreihen über die ganze Fahrt",
        "Strecke und Energie im Verlauf, Runden und Pausen",
        "GPS-Route – auch virtuelle Routen aus Zwift oder MyWhoosh",
        "Kennzahlen wie Normalized Power, TSS und Intensity Factor als Metadaten",
        "Bei Läufen und Schwimmen zusätzlich Laufdynamik und Bahnen",
    ],
    "en": [
        "Heart rate, power, cadence and speed as samples across the whole ride",
        "Distance and energy over time, laps and pauses",
        "GPS route – including virtual routes from Zwift or MyWhoosh",
        "Metrics such as Normalized Power, TSS and Intensity Factor as metadata",
        "For runs and swims also running dynamics and swim lengths",
    ],
}

FAQ = {
    "de": [
        ("Was kostet FITgap?", "Bis zu 10 Aktivitäten sind kostenlos, mit allen Funktionen. Ein einmaliger In-App-Kauf schaltet beliebig viele frei. Kein Abo."),
        ("Was passiert mit meinen Daten?", f"FITgap hat kein Backend und kein Tracking. Zugangsdaten bleiben im Schlüsselbund, Dateien auf dem iPhone. Der <a href=\"{GITHUB}\">Quellcode</a> ist offen."),
        ("Kann ich die App ohne Konto testen?", "Ja. Der Demo-Modus zeigt drei Beispielfahrten mit Route und sichert sie probeweise in Apple Health; beim Beenden werden sie dort wieder entfernt."),
        ("Welche Voraussetzungen gibt es?", "Ein iPhone mit iOS 17 oder neuer."),
    ],
    "en": [
        ("What does FITgap cost?", "Up to 10 activities are free, with every feature. A one-time in-app purchase unlocks any number. No subscription."),
        ("What happens to my data?", f"FITgap has no backend and no tracking. Credentials stay in your keychain, files on your iPhone. The <a href=\"{GITHUB}\">source code</a> is open."),
        ("Can I try it without an account?", "Yes. Demo mode shows three sample rides with routes and saves them to Apple Health as a trial; ending the demo removes them again."),
        ("What do I need?", "An iPhone with iOS 17 or later."),
    ],
}

GUIDES = [
    dict(
        slug="zwift-apple-health",
        link={"de": "Zwift → Apple Health", "en": "Zwift → Apple Health"},
        title={"de": "Zwift-Fahrten in Apple Health – vollständig, ohne Duplikate", "en": "Zwift rides to Apple Health – complete, without duplicates"},
        h1={"de": "Zwift-Fahrten vollständig in Apple Health", "en": "Your Zwift rides, complete in Apple Health"},
        lead={
            "de": "Du fährst in Zwift und willst jede Fahrt mit Leistung, Herzfrequenz, Trittfrequenz und Route in Apple Health haben – nicht nur eine Zusammenfassung und ohne doppelte Trainings? FITgap lädt die Original-FIT-Dateien deines Zwift-Kontos und sichert sie vollständig.",
            "en": "You ride in Zwift and want every ride in Apple Health with power, heart rate, cadence and route – not just a summary, and without duplicate workouts? FITgap downloads the original FIT files from your Zwift account and saves them in full.",
        },
        connect={
            "de": ("Zwift verbinden", "Unter „Konten“ › „Zwift verbinden“ mit deinem Zwift-Konto anmelden. Das Passwort wird nur für die Anmeldung genutzt und nicht gespeichert."),
            "en": ("Connect Zwift", "In “Accounts” › “Connect Zwift”, sign in with your Zwift account. Your password is used only to sign in and is not stored."),
        },
        notes={
            "de": [
                "Zwift hat keine öffentliche Schnittstelle. FITgap nutzt inoffizielle Schnittstellen; Änderungen bei Zwift können die Verbindung unterbrechen.",
                "Lehnt Zwift die Anmeldung ab, zeigt FITgap den Grund, den Zwift nennt.",
                "Virtuelle Fahrten erscheinen mit ihrer Route an den Koordinaten der Zwift-Welt.",
                "Fährst du mit der Apple Watch mit, erkennt FITgap das überlappende Training und überspringt die Fahrt. <a href=\"../apple-health-duplicates/\">So funktioniert die Duplikatprüfung</a>.",
                "Alternative: Exportiert Zwift deine Fahrten in deine Dropbox, lädt FITgap sie auch von dort. <a href=\"../fit-file-apple-health/\">FIT-Dateien und Dropbox</a>.",
            ],
            "en": [
                "Zwift has no public API. FITgap uses unofficial interfaces; changes at Zwift may interrupt the connection.",
                "If Zwift rejects the sign-in, FITgap shows the reason Zwift gives.",
                "Virtual rides show their route at the coordinates of the Zwift world.",
                "If you also record with Apple Watch, FITgap detects the overlapping workout and skips the ride. <a href=\"../../apple-health-duplicates/en/\">How the duplicate check works</a>.",
                "Alternative: if Zwift exports your rides to Dropbox, FITgap loads them from there too. <a href=\"../../fit-file-apple-health/en/\">FIT files and Dropbox</a>.",
            ],
        },
    ),
    dict(
        slug="wahoo-apple-health",
        link={"de": "Wahoo → Apple Health", "en": "Wahoo → Apple Health"},
        title={"de": "Wahoo-Aktivitäten (ELEMNT) in Apple Health – vollständig, ohne Duplikate", "en": "Wahoo (ELEMNT) activities to Apple Health – complete, without duplicates"},
        h1={"de": "Wahoo-Aktivitäten vollständig in Apple Health", "en": "Your Wahoo activities, complete in Apple Health"},
        lead={
            "de": "FITgap lädt die Original-FIT-Dateien deines Wahoo-Kontos, etwa vom ELEMNT-Radcomputer, und sichert sie mit allen Messwerten, Runden und Route in Apple Health. Fahrten, die schon in Health liegen, werden übersprungen.",
            "en": "FITgap downloads the original FIT files from your Wahoo account, for example from your ELEMNT bike computer, and saves them to Apple Health with every metric, lap and route. Rides already in Health are skipped.",
        },
        connect={
            "de": ("Wahoo verbinden", "Unter „Konten“ › „Wahoo verbinden“ auf der Anmeldeseite von Wahoo anmelden und lesenden Zugriff erlauben."),
            "en": ("Connect Wahoo", "In “Accounts” › “Connect Wahoo”, sign in on Wahoo's page and allow read-only access."),
        },
        notes={
            "de": [
                "Offizielle Wahoo-Schnittstelle mit nur lesendem Zugriff.",
                "Große Archive werden seitenweise geladen, unter Einhaltung der Wahoo-Abruflimits. Ein unterbrochener Abruf wird fortgesetzt; bereits geladene Dateien werden übersprungen.",
                "Liegt dieselbe Fahrt auch aus einer anderen Quelle vor, zählt nur die vollständigste Kopie. <a href=\"../apple-health-duplicates/\">Duplikatprüfung</a>.",
            ],
            "en": [
                "Official Wahoo API with read-only access.",
                "Large archives are loaded page by page within Wahoo's rate limits. An interrupted sync resumes; files already downloaded are skipped.",
                "If the same ride also comes from another source, only the most complete copy counts. <a href=\"../../apple-health-duplicates/en/\">Duplicate check</a>.",
            ],
        },
    ),
    dict(
        slug="mywhoosh-apple-health",
        link={"de": "MyWhoosh → Apple Health", "en": "MyWhoosh → Apple Health"},
        title={"de": "MyWhoosh-Fahrten in Apple Health – vollständig, ohne Duplikate", "en": "MyWhoosh rides to Apple Health – complete, without duplicates"},
        h1={"de": "MyWhoosh-Fahrten vollständig in Apple Health", "en": "Your MyWhoosh rides, complete in Apple Health"},
        lead={
            "de": "FITgap lädt die Original-FIT-Dateien deiner MyWhoosh-Fahrten aufs iPhone und sichert sie mit Leistung, Herzfrequenz, Trittfrequenz und virtueller Route in Apple Health – ohne doppelte Trainings.",
            "en": "FITgap downloads the original FIT files of your MyWhoosh rides to your iPhone and saves them to Apple Health with power, heart rate, cadence and the virtual route – without duplicate workouts.",
        },
        connect={
            "de": ("MyWhoosh verbinden", "Unter „Konten“ › „MyWhoosh verbinden“ mit E-Mail und Passwort deines MyWhoosh-Kontos anmelden. Dein Passwort wird nicht gespeichert."),
            "en": ("Connect MyWhoosh", "In “Accounts” › “Connect MyWhoosh”, sign in with the email and password of your MyWhoosh account. Your password is not stored."),
        },
        notes={
            "de": [
                "MyWhoosh hat keine öffentliche Schnittstelle. FITgap nutzt die inoffizielle Schnittstelle der MyWhoosh-Apps; Änderungen bei MyWhoosh können die Verbindung unterbrechen.",
                "Läuft die Sitzung ab, meldest du dich erneut an. Lehnt MyWhoosh die Anmeldung ab, zeigt FITgap den Grund, den MyWhoosh nennt.",
                "Hilfe gesucht? Unter „Konten“ › „Diagnose“ › „Diagnoseprotokoll teilen“ kannst du ein Protokoll ohne Zugangsdaten an deine Support-Anfrage anhängen.",
                "Virtuelle Fahrten erscheinen mit ihrer Route an den Koordinaten der MyWhoosh-Welt.",
            ],
            "en": [
                "MyWhoosh has no public API. FITgap uses the unofficial interface of the MyWhoosh apps; changes at MyWhoosh may interrupt the connection.",
                "When the session expires, simply sign in again. If MyWhoosh rejects the sign-in, FITgap shows the reason MyWhoosh gives.",
                "Need help? In “Accounts” › “Diagnostics” › “Share Diagnostics Log” you can attach a log without credentials to your support request.",
                "Virtual rides show their route at the coordinates of the MyWhoosh world.",
            ],
        },
    ),
    dict(
        slug="hammerhead-karoo-apple-health",
        link={"de": "Hammerhead Karoo → Apple Health", "en": "Hammerhead Karoo → Apple Health"},
        title={"de": "Hammerhead-Karoo-Fahrten in Apple Health – vollständig, ohne Duplikate", "en": "Hammerhead Karoo rides to Apple Health – complete, without duplicates"},
        h1={"de": "Karoo-Fahrten vollständig in Apple Health", "en": "Your Karoo rides, complete in Apple Health"},
        lead={
            "de": "FITgap lädt die Original-FIT-Dateien deines Hammerhead-Kontos und sichert deine Karoo-Fahrten mit allen Messwerten, Runden und Route in Apple Health. Bereits vorhandene Trainings werden übersprungen.",
            "en": "FITgap downloads the original FIT files from your Hammerhead account and saves your Karoo rides to Apple Health with every metric, lap and route. Workouts already there are skipped.",
        },
        connect={
            "de": ("Hammerhead verbinden", "Unter „Konten“ › „Hammerhead verbinden“ bei Hammerhead anmelden und lesenden Zugriff auf Aktivitäten erlauben."),
            "en": ("Connect Hammerhead", "In “Accounts” › “Connect Hammerhead”, sign in at Hammerhead and allow read-only access to activities."),
        },
        notes={
            "de": [
                "Offizielle Hammerhead-Schnittstelle mit nur lesendem Zugriff.",
                "Trennen widerruft auch die Freigabe bei Hammerhead. Geladene Dateien bleiben erhalten.",
                "Alternative: Exportiert dein Karoo in deine Dropbox, lädt FITgap die Dateien auch von dort. <a href=\"../fit-file-apple-health/\">FIT-Dateien und Dropbox</a>.",
            ],
            "en": [
                "Official Hammerhead API with read-only access.",
                "Disconnecting also revokes access at Hammerhead. Downloaded files are kept.",
                "Alternative: if your Karoo exports to Dropbox, FITgap loads the files from there too. <a href=\"../../fit-file-apple-health/en/\">FIT files and Dropbox</a>.",
            ],
        },
    ),
    dict(
        slug="intervals-icu-apple-health",
        link={"de": "intervals.icu → Apple Health", "en": "intervals.icu → Apple Health"},
        title={"de": "intervals.icu in Apple Health – Garmin, COROS, Suunto, Polar als FIT", "en": "intervals.icu to Apple Health – Garmin, COROS, Suunto, Polar as FIT"},
        h1={"de": "Von intervals.icu vollständig in Apple Health", "en": "From intervals.icu, complete in Apple Health"},
        lead={
            "de": "Über intervals.icu kommen auch Fahrten von Garmin, COROS, Suunto, Polar und anderen Geräten nach Apple Health. FITgap lädt die Original-FIT-Dateien über die offizielle Schnittstelle und sichert sie vollständig, ohne Duplikate.",
            "en": "Through intervals.icu, rides from Garmin, COROS, Suunto, Polar and other devices reach Apple Health too. FITgap downloads the original FIT files through the official API and saves them in full, without duplicates.",
        },
        connect={
            "de": ("intervals.icu verbinden", "In intervals.icu unter Settings › Developer Settings API-Key und Athlete-ID kopieren und in FITgap unter „Konten“ › „intervals.icu verbinden“ eintragen."),
            "en": ("Connect intervals.icu", "In intervals.icu, copy your API key and athlete ID from Settings › Developer Settings and enter them in FITgap under “Accounts” › “Connect intervals.icu”."),
        },
        notes={
            "de": [
                "Geladen werden Aktivitäten, deren Originaldatei eine FIT ist. Von Strava importierte Aktivitäten sowie GPX- und TCX-Dateien werden übersprungen.",
                "Der API-Key läuft nicht ab. Erzeugst du in intervals.icu einen neuen, endet der Zugriff von FITgap.",
                "Kommt dieselbe Fahrt zusätzlich aus Wahoo, Zwift oder einer anderen Quelle, zählt nur die vollständigste Kopie. <a href=\"../apple-health-duplicates/\">Duplikatprüfung</a>.",
            ],
            "en": [
                "FITgap loads activities whose original file is a FIT. Activities imported from Strava and GPX or TCX files are skipped.",
                "The API key does not expire. Generating a new one in intervals.icu ends FITgap's access.",
                "If the same ride also comes from Wahoo, Zwift or another source, only the most complete copy counts. <a href=\"../../apple-health-duplicates/en/\">Duplicate check</a>.",
            ],
        },
    ),
    dict(
        slug="fit-file-apple-health",
        link={"de": "FIT-Datei & Dropbox → Apple Health", "en": "FIT file & Dropbox → Apple Health"},
        title={"de": "FIT-Datei in Apple Health importieren – auch aus Dropbox", "en": "Import a FIT file into Apple Health – also from Dropbox"},
        h1={"de": "Jede FIT-Datei vollständig in Apple Health", "en": "Any FIT file, complete in Apple Health"},
        lead={
            "de": "Du hast eine FIT-Datei von Garmin, Rouvy, TrainerRoad, Bryton oder Karoo und willst sie mit allen Messwerten in Apple Health haben? FITgap importiert sie oder lädt sie automatisch aus deiner Dropbox.",
            "en": "You have a FIT file from Garmin, Rouvy, TrainerRoad, Bryton or Karoo and want it in Apple Health with every metric? FITgap imports it or loads it automatically from your Dropbox.",
        },
        steps={
            "de": [
                ("FITgap installieren", INSTALL["de"][1]),
                ("FIT-Datei öffnen", "Eine .fit-Datei oder ein ZIP-Archiv in der Dateien-App, in Mail oder einer anderen App mit FITgap öffnen – oder in „Aktivitäten“ über „FIT importieren“ mehrere auf einmal wählen. Auch ein kompletter Garmin-Kontoexport mit Archiven in Archiven geht."),
                ("Oder Dropbox verbinden", "Unter „Konten“ › „Dropbox verbinden“. FITgap lädt FIT-Dateien aus dem Ordner „Apps“, in den z. B. Zwift, Wahoo ELEMNT, Karoo, Rouvy oder TrainerRoad automatisch exportieren. Spätere Abgleiche laden nur Änderungen."),
                SAVE["de"],
            ],
            "en": [
                ("Install FITgap", INSTALL["en"][1]),
                ("Open a FIT file", "Open a .fit file or ZIP archive from the Files app, Mail or another app in FITgap – or pick several at once with “Import FIT” in “Activities”. Even a full Garmin account export with archives inside archives works."),
                ("Or connect Dropbox", "In “Accounts” › “Connect Dropbox”. FITgap loads FIT files from the “Apps” folder, where Zwift, Wahoo ELEMNT, Karoo, Rouvy or TrainerRoad export automatically. Later syncs only fetch changes."),
                SAVE["en"],
            ],
        },
        notes={
            "de": [
                "Ungültige Dateien werden übersprungen, der Rest läuft weiter; am Ende zeigt eine Zusammenfassung, was importiert wurde. Eine Datei, die schon in FITgap liegt, kommt nicht doppelt hinzu.",
                "Dropbox wird nur lesend genutzt; FITgap lädt ausschließlich .fit-Dateien und prüft jede vor dem Speichern.",
                "Jede FIT liegt zusätzlich in der Dateien-App unter „Auf meinem iPhone“ › „FITgap“.",
            ],
            "en": [
                "Invalid files are skipped and the rest continues; a summary at the end shows what was imported. A file already in FITgap is not added twice.",
                "Dropbox is used read-only; FITgap downloads only .fit files and verifies each before storing it.",
                "Every FIT also appears in the Files app under “On My iPhone” › “FITgap”.",
            ],
        },
    ),
    dict(
        slug="apple-health-duplicates",
        link={"de": "Doppelte Trainings vermeiden", "en": "Avoid duplicate workouts"},
        title={"de": "Doppelte Trainings in Apple Health vermeiden – Wahoo, Zwift, Apple Watch", "en": "Avoid duplicate workouts in Apple Health – Wahoo, Zwift, Apple Watch"},
        h1={"de": "Keine doppelten Trainings in Apple Health", "en": "No duplicate workouts in Apple Health"},
        lead={
            "de": "Apple Watch, die Anbieter-App und ein Export-Tool schreiben dieselbe Fahrt – und plötzlich zählen Aktivitätsringe und Statistiken doppelt. FITgap prüft vor jedem Schreiben, ob das Training schon in Apple Health liegt.",
            "en": "Apple Watch, the provider's app and an export tool all write the same ride – and suddenly your activity rings and statistics count twice. FITgap checks before every write whether the workout is already in Apple Health.",
        },
        steps_title={"de": "So prüft FITgap", "en": "How FITgap checks"},
        steps={
            "de": [
                ("Eigene Exporte", "Was FITgap schon einmal gesichert hat, wird erkannt und nicht erneut geschrieben."),
                ("Trainings anderer Apps", "Überschneidet sich ein Training in Health zeitlich mit der Aktivität – etwa von Apple Watch, HealthFit oder der Anbieter-App –, wird sie übersprungen."),
                ("Mehrere Quellen", "Kommt dieselbe Fahrt aus mehreren Quellen, zeigt die Liste nur die Kopie mit den meisten Datenreihen; nur sie wird gesichert. Die anderen bleiben in den Details sichtbar."),
                ("Nur mit Bestätigung", "Willst du trotzdem sichern, geht das erst nach einer Warnung mit „Trotzdem in Health sichern“."),
            ],
            "en": [
                ("Own exports", "Anything FITgap saved before is recognised and not written again."),
                ("Other apps' workouts", "If a workout in Health overlaps the activity in time – from Apple Watch, HealthFit or the provider's app – the activity is skipped."),
                ("Several sources", "When the same ride comes from several sources, the list shows only the copy with the most data streams; only that one is saved. The others stay visible in the details."),
                ("Only when you confirm", "To save anyway, confirm a warning with “Save to Health Anyway”."),
            ],
        },
        notes={
            "de": [
                "Auch in der Jahresstatistik zählt ein Training, das in FITgap und in Health liegt, nur einmal.",
                "Funktioniert mit allen Quellen: <a href=\"../zwift-apple-health/\">Zwift</a>, <a href=\"../wahoo-apple-health/\">Wahoo</a>, <a href=\"../mywhoosh-apple-health/\">MyWhoosh</a>, <a href=\"../hammerhead-karoo-apple-health/\">Hammerhead</a>, <a href=\"../intervals-icu-apple-health/\">intervals.icu</a>, Dropbox und importierte FIT-Dateien.",
            ],
            "en": [
                "In the year statistics too, a workout that is both in FITgap and in Health counts once.",
                "Works with every source: <a href=\"../../zwift-apple-health/en/\">Zwift</a>, <a href=\"../../wahoo-apple-health/en/\">Wahoo</a>, <a href=\"../../mywhoosh-apple-health/en/\">MyWhoosh</a>, <a href=\"../../hammerhead-karoo-apple-health/en/\">Hammerhead</a>, <a href=\"../../intervals-icu-apple-health/en/\">intervals.icu</a>, Dropbox and imported FIT files.",
            ],
        },
    ),
]

CSS = """:root{--bg:#fff;--fg:#1d1d1f;--muted:#6e6e73;--card:#f5f5f7;--accent:#0a5cff;--line:#d2d2d7}
@media (prefers-color-scheme:dark){:root{--bg:#000;--fg:#f5f5f7;--muted:#a1a1a6;--card:#1c1c1e;--accent:#4d8dff;--line:#38383a}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.6 -apple-system,BlinkMacSystemFont,"SF Pro Text","Helvetica Neue",Arial,sans-serif;-webkit-font-smoothing:antialiased}
a{color:var(--accent);text-decoration:none}a:hover{text-decoration:underline}
.wrap{max-width:820px;margin:0 auto;padding:0 20px}
nav{display:flex;justify-content:space-between;align-items:center;gap:12px;padding:18px 0 8px;font-size:15px}
nav .brand{display:flex;align-items:center;gap:10px;font-weight:600;color:var(--fg)}
nav .brand img{width:32px;height:32px;border-radius:8px}
h1{font-size:clamp(30px,5vw,44px);line-height:1.12;letter-spacing:-.02em;margin:32px 0 16px}
.lead{font-size:clamp(18px,2.2vw,20px);color:var(--muted);margin:0 0 24px}
h2{font-size:24px;line-height:1.2;margin:40px 0 16px}
.badge img{display:block;height:48px;width:auto}
.steps{counter-reset:s;display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:14px;padding:0;list-style:none;margin:0}
.steps li{counter-increment:s;background:var(--card);border-radius:18px;padding:20px;font-weight:600}
.steps li::before{content:counter(s);display:grid;place-items:center;width:30px;height:30px;border-radius:50%;background:var(--accent);color:#fff;margin-bottom:10px}
.steps .sub{display:block;font-weight:400;color:var(--muted);font-size:16px;margin-top:4px}
.split{display:grid;grid-template-columns:1fr;gap:24px;align-items:start}
@media(min-width:700px){.split{grid-template-columns:1fr 240px}}
.split img{width:100%;height:auto;border-radius:24px;border:1px solid var(--line)}
ul{padding-left:1.2em}li{margin:6px 0}
dt{font-weight:600;margin-top:14px}dd{margin:4px 0 0;color:var(--muted)}
.more{display:flex;flex-wrap:wrap;gap:8px;padding:0;list-style:none}
.more a{display:inline-block;background:var(--card);border-radius:980px;padding:6px 14px;font-size:15px}
.facts{width:100%;border-collapse:collapse}.facts th,.facts td{text-align:left;padding:8px 0;border-bottom:1px solid var(--line);vertical-align:top}.facts th{width:34%;font-weight:600;padding-right:12px}
footer{border-top:1px solid var(--line);margin-top:48px;padding:24px 0 40px;color:var(--muted);font-size:14px;text-align:center}
footer a{color:var(--muted);text-decoration:underline}"""


def url(slug, lang):
    return f"{BASE}{slug}/" + ("en/" if lang == "en" else "")


def rel_root(lang):
    return "../../" if lang == "en" else "../"


def other_href(lang):
    return "../" if lang == "en" else "en/"


def page(slug, lang, title, description, body, image="header-en.png"):
    u = UI[lang]
    r = rel_root(lang)
    other = "de" if lang == "en" else "en"
    return f"""<!doctype html>
<html lang="{lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{escape(title)} | FITgap</title>
<meta name="description" content="{escape(description)}">
<link rel="canonical" href="{url(slug, lang)}">
<link rel="alternate" hreflang="{lang}" href="{url(slug, lang)}">
<link rel="alternate" hreflang="{other}" href="{url(slug, other)}">
<link rel="alternate" hreflang="x-default" href="{url(slug, 'en')}">
<meta property="og:type" content="article">
<meta property="og:title" content="{escape(title)}">
<meta property="og:description" content="{escape(description)}">
<meta property="og:url" content="{url(slug, lang)}">
<meta property="og:image" content="{BASE}assets/{image}">
<meta name="twitter:card" content="summary_large_image">
<meta name="apple-itunes-app" content="app-id=6825090575">
<link rel="icon" href="{r}assets/logo.png">
<style>
{CSS}
</style>
</head>
<body>
<div class="wrap">
<nav><a class="brand" href="{r}"><img src="{r}assets/logo.png" alt="" width="32" height="32">FITgap</a><span><a href="{other_href(lang)}" hreflang="{other}" lang="{other}">{u['other']}</a> · <a href="{GITHUB}">GitHub</a></span></nav>
{body}
<footer>
<p>{u['disclaimer']}</p>
<p><a href="{r}">{u['home']}</a> · <a href="{r}press/{'en/' if lang == 'en' else ''}">{u['press']}</a> · <a href="{r}{u['privacy_path']}">{u['privacy']}</a> · <a href="{GITHUB}/blob/main/LICENSE">Apache-2.0</a></p>
</footer>
</div>
</body>
</html>
"""


def badge(lang):
    u = UI[lang]
    return f'<p><a class="badge" href="{STORE}"><img src="{rel_root(lang)}assets/{u["badge"]}" alt="{u["badge_alt"]}" width="120" height="40"></a></p>'


def guide_body(g, lang):
    u = UI[lang]
    r = rel_root(lang)
    steps = g.get("steps", {}).get(lang) or [INSTALL[lang], g["connect"][lang], LOAD[lang], SAVE[lang]]
    steps_html = "\n".join(f'<li>{escape(t)}<span class="sub">{escape(d)}</span></li>' for t, d in steps)
    health = "\n".join(f"<li>{escape(x)}</li>" for x in HEALTH[lang])
    notes = "\n".join(f"<li>{x}</li>" for x in g["notes"][lang])
    faq = "\n".join(f"<dt>{escape(q)}</dt><dd>{a}</dd>" for q, a in FAQ[lang])
    more = "\n".join(
        f'<li><a href="{r}{o["slug"]}/{"en/" if lang == "en" else ""}">{escape(o["link"][lang])}</a></li>'
        for o in GUIDES if o["slug"] != g["slug"]
    )
    steps_title = g.get("steps_title", {}).get(lang, u["steps"])
    return f"""<h1>{escape(g['h1'][lang])}</h1>
<p class="lead">{escape(g['lead'][lang])}</p>
{badge(lang)}
<h2>{escape(steps_title)}</h2>
<ol class="steps">
{steps_html}
</ol>
<div class="split">
<div>
<h2>{u['health']}</h2>
<ul>
{health}
</ul>
<h2>{u['notes']}</h2>
<ul>
{notes}
</ul>
</div>
<img src="{r}assets/{u['shot']}?v=0.3.0" alt="{u['shot_alt']}" width="560" height="1217" loading="lazy">
</div>
<h2>{u['faq']}</h2>
<dl>
{faq}
</dl>
{badge(lang)}
<h2>{u['more']}</h2>
<ul class="more">
{more}
</ul>"""


PRESS = {
    "de": dict(
        title="Presse – FITgap",
        description="Pressematerial zu FITgap: Kurzbeschreibung, Fakten, Logo und Screenshots.",
        h1="Presse",
        lead="FITgap bringt Radfahrten von Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox und intervals.icu als Original-FIT-Dateien vollständig nach Apple Health – mit allen Messwerten, Runden und Route, ohne doppelte Trainings. Die App ist Open Source und kommt ohne Backend aus.",
        short_h="Kurzbeschreibung",
        short="FITgap ist eine iPhone-App für Radfahrer und Indoor-Fahrer. Sie lädt die Original-FIT-Dateien aus Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox und intervals.icu oder importiert beliebige FIT-Dateien und sichert sie vollständig in Apple Health: Herzfrequenz, Leistung, Trittfrequenz, Geschwindigkeit, Runden, Pausen, Route und Kennzahlen wie TSS. Vor jedem Schreiben prüft FITgap, ob das Training schon in Health liegt, etwa von der Apple Watch. Dazu kommen eine Jahresstatistik mit Zielen, Routenkarten mit Fotos und der Export beliebiger Health-Trainings als FIT. FITgap hat kein Backend und kein Tracking; der Quellcode steht unter der Apache-Lizenz 2.0.",
        facts_h="Fakten",
        facts=[
            ("Entwickler", "Florian Wildt (unabhängig)"),
            ("Plattform", "iPhone, iOS 17 oder neuer; zweispaltig auf dem aufgeklappten iPhone Duo"),
            ("Sprachen", "Deutsch, Englisch"),
            ("Preis", "Kostenlos für bis zu 10 Aktivitäten mit allen Funktionen; unbegrenzt per einmaligem In-App-Kauf, kein Abo"),
            ("Quellen", "Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu (darüber u. a. Garmin, COROS, Suunto, Polar), FIT-Import"),
            ("Datenschutz", "Kein Backend, kein Tracking, Daten bleiben auf dem iPhone"),
            ("Lizenz", "Apache 2.0 (Name, Logo und App-Symbol ausgenommen)"),
        ],
        assets_h="Bilder",
        assets_note="Frei für Berichte über FITgap. Für weitere Formate oder Fragen:",
        contact_h="Kontakt",
        shots=[("logo.png", "App-Symbol"), ("header-de.png", "Titelbild"), ("shot-list-de.png", "Aktivitätenliste"), ("shot-detail-de.png", "Aktivitätsdetails"), ("shot-stats-de.png", "Jahresstatistik"), ("shot-duo-split-de.png", "iPhone Duo, zweispaltig")],
    ),
    "en": dict(
        title="Press – FITgap",
        description="Press kit for FITgap: short description, facts, logo and screenshots.",
        h1="Press",
        lead="FITgap brings rides from Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox and intervals.icu to Apple Health as original FIT files, complete with every metric, lap and route and without duplicate workouts. The app is open source and has no backend.",
        short_h="Short description",
        short="FITgap is an iPhone app for cyclists and indoor riders. It downloads the original FIT files from Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox and intervals.icu, or imports any FIT file, and saves them to Apple Health in full: heart rate, power, cadence, speed, laps, pauses, route and metrics such as TSS. Before every write, FITgap checks whether the workout is already in Health, for example from Apple Watch. It also offers year statistics with goals, route maps with photos and the export of any Health workout as FIT. FITgap has no backend and no tracking; the source code is licensed under Apache 2.0.",
        facts_h="Facts",
        facts=[
            ("Developer", "Florian Wildt (independent)"),
            ("Platform", "iPhone, iOS 17 or later; two columns on the unfolded iPhone Duo"),
            ("Languages", "English, German"),
            ("Price", "Free for up to 10 activities with every feature; unlimited with a one-time in-app purchase, no subscription"),
            ("Sources", "Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu (covering Garmin, COROS, Suunto, Polar and more), FIT import"),
            ("Privacy", "No backend, no tracking, data stays on the iPhone"),
            ("License", "Apache 2.0 (name, logo and app icon excluded)"),
        ],
        assets_h="Images",
        assets_note="Free to use in coverage of FITgap. For other formats or questions:",
        contact_h="Contact",
        shots=[("logo.png", "App icon"), ("header-en.png", "Header image"), ("shot-list-en.png", "Activity list"), ("shot-detail-en.png", "Activity details"), ("shot-stats-en.png", "Year statistics"), ("shot-duo-split-en.png", "iPhone Duo, two columns")],
    ),
}


def press_body(lang):
    p = PRESS[lang]
    r = rel_root(lang)
    facts = "\n".join(f"<tr><th>{escape(k)}</th><td>{escape(v)}</td></tr>" for k, v in p["facts"])
    facts += f'\n<tr><th>App Store</th><td><a href="{STORE}">{STORE}</a></td></tr>'
    facts += f'\n<tr><th>Website</th><td><a href="{BASE}">{BASE}</a></td></tr>'
    shots = "\n".join(f'<li><a href="{r}assets/{f}" download>{escape(n)}</a> ({f})</li>' for f, n in p["shots"])
    return f"""<h1>{p['h1']}</h1>
<p class="lead">{escape(p['lead'])}</p>
{badge(lang)}
<h2>{p['short_h']}</h2>
<p>{escape(p['short'])}</p>
<h2>{p['facts_h']}</h2>
<table class="facts">
{facts}
</table>
<h2>{p['assets_h']}</h2>
<ul>
{shots}
</ul>
<p>{p['assets_note']} <a href="mailto:{MAIL}">{MAIL}</a></p>
<h2>{p['contact_h']}</h2>
<p><a href="mailto:{MAIL}">{MAIL}</a></p>"""


def write(slug, lang, html):
    path = ROOT / slug / ("en" if lang == "en" else "") / "index.html"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(html, encoding="utf-8")
    return path


def main():
    urls = [BASE]
    for g in GUIDES:
        for lang in ("de", "en"):
            write(g["slug"], lang, page(g["slug"], lang, g["title"][lang], g["lead"][lang], guide_body(g, lang),
                                        image=f"header-{lang}.png"))
            urls.append(url(g["slug"], lang))
    for lang in ("de", "en"):
        p = PRESS[lang]
        write("press", lang, page("press", lang, p["title"], p["description"], press_body(lang), image=f"header-{lang}.png"))
        urls.append(url("press", lang))
    urls += [f"{BASE}privacy/", f"{BASE}privacy/en/"]
    entries = "\n".join(f"  <url><loc>{u}</loc></url>" for u in urls)
    (ROOT / "sitemap.xml").write_text(
        f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n{entries}\n</urlset>\n',
        encoding="utf-8")
    print(f"{len(urls)} URLs in sitemap.xml")


if __name__ == "__main__":
    main()
