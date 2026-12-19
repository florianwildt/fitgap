# FITgap

[English](README.md) · [Website](https://florianwildt.github.io/fitgap/) · [Datenschutzerklärung](https://florianwildt.github.io/fitgap/privacy/)

![FITgap – Deine Fahrten von Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox und intervals.icu, direkt in Apple Health](docs/assets/header-de.png)

FITgap ist eine schlanke Open-Source-iPhone-App, die deine **Original-FIT-Dateien** von Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox und intervals.icu herunterlädt oder FIT-Dateien importiert, die du darin öffnest. Sie sichert sie mit allen Messwerten, Runden und Route ohne Dubletten in Apple Health oder übergibt sie unverändert über das native Share Sheet an Apps wie [HealthFit](https://apps.apple.com/app/healthfit/id1202650514). Die Dateien werden weder konvertiert noch neu kodiert.

- Ab iOS 17, SwiftUI mit nativen Bedienelementen
- Hell- und Dunkelmodus, deutsche und englische Oberfläche (nach iOS-Sprache, Englisch als Fallback)
- Zweispaltige Ansicht auf breiten Displays wie dem aufgeklappten iPhone Duo und im Querformat
- Kein Backend, kein Tracking, keine externen Abhängigkeiten

<p>
  <img src="docs/assets/shot-list-de.png" width="200" alt="Aktivitätenliste">
  <img src="docs/assets/shot-detail-de.png" width="200" alt="Aktivitätsdetails">
  <img src="docs/assets/shot-duo-narrow-de.png" width="200" alt="iPhone Duo zugeklappt">
</p>
<p><img src="docs/assets/shot-duo-split-de.png" width="620" alt="Zweispaltige Ansicht auf dem aufgeklappten iPhone Duo"></p>

## Funktionen

- **Wahoo, Zwift, MyWhoosh, Hammerhead und intervals.icu:** Beliebige dieser Konten verbinden und alle Aktivitäten samt Original-FIT laden. Vorhandene Dateien werden bei späteren Abgleichen übersprungen. Über intervals.icu sind auch Fahrten von Garmin, COROS, Suunto, Polar und anderen Geräten abgedeckt.
- **Dropbox:** Lädt die FIT-Dateien, die Dienste wie Zwift, Wahoo ELEMNT, Karoo, Rouvy oder TrainerRoad automatisch nach `/Apps` in deiner Dropbox exportieren. Spätere Abgleiche holen nur Änderungen.
- **FIT-Dateien importieren:** `.fit`-Dateien aus der Dateien-App, Mail oder einer anderen App in FITgap öffnen oder mehrere direkt in der App auswählen, z. B. Exporte von Garmin, TrainerRoad, Rouvy, Bryton oder Karoo oder Dateien aus iCloud Drive, Dropbox oder Google Drive. ZIP-Archive werden direkt gelesen, auch Archive in Archiven wie ein vollständiger Garmin-Kontoexport; importiert werden nur die `.fit`-Dateien darin. Ungültige Dateien werden übersprungen, der Rest läuft weiter; eine Zusammenfassung nennt sie am Ende. Eine schon vorhandene Datei kommt nicht doppelt hinzu. Importierte Aktivitäten durchlaufen Dublettenprüfung und Health-Export wie jede andere Quelle.
- **Dubletten:** Liefern mehrere Quellen dasselbe Training, zeigt die Liste nur die Kopie mit den meisten Messreihen und Kennzahlen; sie wird geteilt und in Health gesichert. Die übrigen Kopien bleiben gespeichert und stehen in den Details.
- **Teilen:** Eine FIT oder eine Mehrfachauswahl ans System-Share-Sheet übergeben, z. B. an HealthFit. Geteilte Aktivitäten werden in der Liste markiert.
- **Apple Health:** Aktivitäten als Trainings sichern, mit allen Messwerten, für die Health einen Typ hat (Herzfrequenz, Leistung, Trittfrequenz, Geschwindigkeit, Laufdynamik, Strecke, Energie, Schwimmbahnen), Runden, Pausen, Route und der Session-Zusammenfassung als Metadaten. Einzeln, per Auswahl oder automatisch für neue Aktivitäten. Bereits in Health vorhandene Trainings, von FITgap oder einer anderen App, werden erkannt und übersprungen.
- **Details:** Strecke, Dauer, Durchschnitts- und Höchstgeschwindigkeit, Herzfrequenz, Trittfrequenz, Leistung, Höhenmeter und mehr, lokal aus der FIT-Session gelesen. Grafiken zeigen Herzfrequenz, Leistung, Trittfrequenz, Geschwindigkeit und Höhe über Strecke oder Zeit, mit Höhenprofil im Hintergrund und Werten beim Berühren; bei Leistungsdaten kommen Leistungsverteilung, Leistungskurve und, wenn die FIT einen FTP-Wert enthält, Leistungszonen dazu. Das gilt auch für Trainings aus Apple Health.
- **Streckenkarte:** Liste und Details zeigen die aufgezeichnete Strecke auf einer Apple-Karte, nach Tempo in sanften Pastellfarben eingefärbt (Koralle langsam, Gelb mittel, Mint schnell) mit Start und Ziel; virtuelle Fahrten aus Zwift oder MyWhoosh liegen an den Koordinaten ihrer Spielwelt. Ein Tipp auf die Karte in den Details öffnet sie bildschirmfüllend zum Hineinzoomen. Den Kartentyp „Standard“ oder „Satellit“ wählst du unter „Konten“ › „Karte“ oder in der großen Karte. Aktivitäten ohne Positionen zeigen keine Karte.
- **Jahresstatistik:** Ein eigener Tab fasst jedes Jahr für alle Sportarten oder eine Sportart zusammen (Radfahren, Laufen, Schwimmen, Gehen, Wandern, Rudern, Paddeln, Skilanglauf, Ski alpin & Snowboard, Krafttraining, Yoga, Fitnessgeräte; nur Sportarten mit Trainings erscheinen): Strecke, Zeit, Höhenmeter, Aktivitäten, aktive Tage und Energie, jeweils im Vergleich mit einem anderen Jahr, im laufenden Jahr bis zum selben Datum. Animierte Grafiken zeigen die aufsummierte Jahreskurve und die Monatssummen, auf Wunsch für bis zu fünf oder alle Jahre nebeneinander, die Anteile der Sportarten und einen Kalender der aktiven Tage. Jahresziele je Sportart und Kennzahl, etwa Kilometer beim Radfahren oder Höhenmeter, zeigen Fortschritt, Ziellinie in der Jahreskurve und Prognose bis zum Jahresende; sie bleiben auf dem Gerät. Bestwerte des Jahres und aller Jahre öffnen ihre Aktivität, die längste Serie listet ihre Tage. Mit Erlaubnis zählen auch Trainings aller Apps aus Apple Health, etwa von der Apple Watch; ein Training, das auch in FITgap liegt, zählt einmal. Fehlende Strecken und Energie werden aus den Health-Messwerten summiert. Schritte und Gehstrecke aus Health erscheinen als Alltagsbewegung mit eigenen Seiten: Jahresziel, Jahresverlauf, Monate, Kalender und Bestwerte.
- **Trainings aus Apple Health:** Trainings, die andere Apps in Health gesichert haben, etwa die Apple Watch, erscheinen mit Streckenvorschau in der Liste, sofern keine FITgap-Aktivität denselben Zeitraum abdeckt; „Apple Health“ ist eine Quelle im Filter. Ihre Details zeigen Herzfrequenz, Leistung, Trittfrequenz, Tempo, Atemfrequenz, Schritte oder Schwimmzüge, die Strecke mit Fotos, Runden, Pausen und Gerät. „Als FIT teilen“ erzeugt aus den Health-Messwerten eine FIT-Datei mit Route, Runden und Pausen, z. B. für Strava oder intervals.icu.
- **Freigaben:** Unter „Konten“ › „Freigaben“ zeigt FITgap, ob der Zugriff auf Apple Health und Fotos noch offen ist, fragt ihn mit einem Tipp an und öffnet für bereits beantwortete Freigaben die Einstellungen.
- **Fotos:** Mit Zugriff auf die Fotomediathek zeigen die Details die Fotos, die während der Aktivität entstanden sind. Auf der großen Streckenkarte erscheinen sie als Vorschaubilder am Aufnahmeort oder nach Aufnahmezeit auf der Strecke; nahe beieinander liegende Fotos werden gestapelt, bis du hineinzoomst. Ein Tipp öffnet das Foto in groß, die übrigen erreichst du per Wischen.
- **Suche und Filter** über alle heruntergeladenen Aktivitäten: Zeitraum (letzte 7 oder 30 Tage, letzte 12 Monate, dieses oder letztes Jahr), Aktivitätstyp und Datenquelle.
- **Dateien-App:** Jede geladene FIT liegt zusätzlich unter *Auf meinem iPhone › FITgap*.
- **Große Archive:** Seitenweiser Abgleich mit Fortsetzung, Beachtung der Abruflimits von Wahoo und Dropbox und abbrechbare Downloads. Ab iOS 26 läuft ein selbst gestarteter Abgleich oder Health-Export nach dem Verlassen der App weiter, mit Fortschritt in der Dynamic Island.
- **Integrität:** Downloads werden atomar gespeichert und vor dem Teilen per SHA-256 geprüft.
- **Kostenlos testen:** FITgap ist für bis zu 10 Aktivitäten kostenlos, geladen oder importiert, mit allen Funktionen. Ein einmaliger In-App-Kauf lädt und importiert beliebig viele. Eine gezählte Aktivität bleibt gezählt, auch wenn ihre Datei gelöscht wird. Wer die frühere kostenpflichtige App gekauft hat, behält alles ohne erneuten Kauf.
- **Bewertung:** Nach drei in Apple Health gesicherten Trainings bittet FITgap über den iOS-Dialog um eine Bewertung im App Store, höchstens einmal je Version und nie im Demo-Modus; ob er erscheint, entscheidet iOS.
- **Demo-Modus:** App ohne Konto mit drei Beispielfahrten samt Strecken ausprobieren, auch den Export nach Apple Health. Zurücksetzen oder Beenden der Demo entfernt die Demo-Trainings wieder aus Health.
- **Diagnoseprotokoll:** *Konten › Diagnose › Diagnoseprotokoll teilen*, ebenso unter jedem Hinweis in *Konten* und auf der Seite einer Datenquelle, übergibt eine lokale Textdatei ans Share Sheet, etwa als Anhang einer Support-E-Mail. Sie enthält Startzeiten (App-Version, Gerätemodell, iOS-Version, Anzahl der Aktivitäten), Beginn und Ergebnis von Verbindungen und Abgleichen angezeigte Fehler mit Fehlertyp sowie nicht in Apple Health gespeicherte Routen (fehlende Berechtigung „Trainingsrouten“ oder Speicherfehler); bei einer abgelehnten Anmeldung bei MyWhoosh oder Zwift den vom Anbieter genannten Grund und die Feldnamen der Antwort ohne Werte. Keine Tokens, Passwörter oder Trainingsinhalte. Sie entsteht nur auf dem Gerät und wird nie automatisch gesendet.

## Bauen und starten

1. `FITgap.xcodeproj` in Xcode öffnen, Scheme **FITgap** wählen.
2. Unter **Signing & Capabilities** das eigene Team wählen und bei Bedarf eine eigene eindeutige Bundle-ID setzen.
3. Simulator oder iPhone als Ziel wählen und ausführen.

Swift-Paket-Tests:

```bash
swift test
```

Schlüsselbund-, Sync-Lebenszyklus- und UI-Tests sind im Xcode-Scheme enthalten.

## Eigene Konten und API-Zugang

- **Wahoo** nutzt OAuth 2.0 mit PKCE (`fitgap://oauth/wahoo`, Scopes `user_read workouts_read`) und eine öffentliche Client-ID, kein Client-Secret. Die Client-ID steht in `Sources/FITgapCore/WahooOAuth.swift`. Für eine eigene Version im [Wahoo-Cloud-API-Portal](https://cloud-api.wahooligan.com/) eine eigene Anwendung registrieren und deren Client-ID und Redirect-URI verwenden.
- **Zwift** bietet keine öffentliche API. FITgap nutzt inoffizielle Schnittstellen mit einer öffentlichen Client-ID, die Zwift jederzeit ändern oder einschränken kann. Das Passwort wird nur vorübergehend zur Anmeldung verwendet und nie gespeichert.
- **MyWhoosh** bietet ebenfalls keine öffentliche API. FITgap meldet sich mit E-Mail und Passwort über die inoffizielle Schnittstelle der MyWhoosh-Apps an und speichert nur das Zugangstoken, die Kontokennung (`WhooshId`) und eine zufällig erzeugte Gerätekennung, damit MyWhoosh das Gerät bei einer neuen Anmeldung wiedererkennen kann. Eine Token-Erneuerung ist nicht bekannt; nach Ablauf der Sitzung ist eine neue Anmeldung nötig. FIT-Dateien werden über signierte Downloadlinks ohne Zugangstoken geladen. MyWhoosh kann diese Schnittstelle jederzeit ändern oder einschränken.
- **Hammerhead** nutzt die offizielle API mit OAuth 2.0 (Scope `activity:read`). Hammerhead verlangt bei jeder Token-Anfrage ein Client-Secret und bietet kein PKCE, deshalb muss die App das Secret enthalten. Es kommt nie ins Repository: Es gehört in `Config/Secrets.xcconfig` (Vorlage `Config/Secrets.example.xcconfig`; Xcode Cloud schreibt die Datei in `ci_scripts/ci_post_clone.sh` aus der geheimen Umgebungsvariable `HAMMERHEAD_CLIENT_SECRET`). Beim Bauen maskiert `scripts/hammerhead-secret.sh` es mit einem pro Build neuen Zufallsschlüssel; das erschwert das Auslesen aus der App nur. Ohne Secret baut die App normal und blendet Hammerhead aus; beim Archivieren (TestFlight/App Store) bricht der Build dagegen mit einem Fehler ab, außer `FITGAP_ALLOW_NO_HAMMERHEAD = YES` ist gesetzt. Hammerhead akzeptiert nur http(s)-Rücksprungadressen, deshalb ist die statische Seite `docs/oauth/hammerhead/` auf GitHub Pages registriert; sie reicht Code und State an `fitgap://oauth/hammerhead` weiter und lädt nichts nach. Für eine eigene Version im Hammerhead Dashboard einen eigenen API-Client anlegen, diese Seite (oder eine eigene Kopie) als Rücksprungadresse eintragen und die Client-ID in `Sources/FITgapCore/HammerheadOAuth.swift` ändern.
- **Dropbox** nutzt die offizielle API v2 mit OAuth 2.0 und PKCE als öffentlicher Client (Rücksprung `db-<App-Key>://2/token`, das Schema, das Dropbox für Mobil-Apps vorsieht; `token_access_type=offline` für einen Refresh-Token), also ohne Client-Secret. FITgap fordert nur `files.metadata.read` und `files.content.read` an. Am wenigsten Zugriff bräuchte eine App mit *App folder*, sie sieht aber nur ihren eigenen Ordner unter `/Apps`, während Zwift, Wahoo, Karoo und andere in ihre eigenen Ordner dort schreiben. Deshalb braucht FITgap *Full Dropbox*, durch die beiden Scopes nur lesend; die App liest `/Apps` rekursiv, lädt nur `.fit`-Dateien und prüft jede vor dem Speichern gegen den Dropbox-Content-Hash und den FIT-Header. Der App-Key steht in `Sources/FITgapCore/DropboxOAuth.swift`; solange er leer ist, blendet die App Dropbox aus. Für eine eigene Version in der [Dropbox App Console](https://www.dropbox.com/developers/apps) eine App mit *Scoped access* und *Full Dropbox* anlegen, die beiden Scopes aktivieren, öffentliche Clients (PKCE) erlauben und den App-Key übernehmen; der Rücksprung ergibt sich daraus.
- **intervals.icu** nutzt die [offizielle API](https://intervals.icu/api-docs.html) mit deinem persönlichen API-Key (HTTP Basic Auth, Benutzer `API_KEY`) und deiner Athleten-ID, beides unter Settings › Developer Settings. Es gibt keine App-Registrierung und kein Client-Secret. FITgap lädt nur die Originaldatei (`/api/v1/activity/{id}/file`, gzip-komprimiert) und nur, wenn sie eine FIT ist; von Strava importierte Aktivitäten sowie GPX- und TCX-Originale werden übersprungen. Der Key läuft nicht ab; wird er bei intervals.icu neu erzeugt, endet der Zugriff von FITgap.

## Datenschutz

- Access- und Refresh-Tokens sowie der intervals.icu-API-Key liegen ausschließlich im lokalen Schlüsselbund (`WhenUnlockedThisDeviceOnly`, ohne iCloud-Synchronisierung).
- Aktivitäten und FIT-Dateien liegen auf dem Gerät unter `Application Support/FITgap/`. Es werden keine Daten an einen Server des Projekts gesendet.
- Der Zugriff auf Apple Health ist optional und wird erst erfragt, wenn du eine Health-Funktion nutzt (Sichern, Statistik, Trainingsdetails oder „Konten“ › „Freigaben“), einmal für alle Werte, die FITgap schreibt und liest. FITgap schreibt Trainings und liest Trainings, Trainingsrouten, Herzfrequenz, Atemfrequenz, Leistung, Trittfrequenz, Tempo, Strecken, aktive Energie, Schritte und Schwimmzüge, um Duplikate zu erkennen, die Jahresstatistik zu berechnen und Trainings anderer Apps anzuzeigen und als FIT zu exportieren, alles auf dem Gerät; über FITgap verlassen keine Health-Daten das Gerät, außer du teilst selbst eine FIT.
- Der Zugriff auf die Fotomediathek ist optional. Fotos werden nur zur Anzeige gelesen; FITgap kopiert sie nicht in den App-Speicher und verändert die Mediathek nicht.
- Karten zeichnet Apple MapKit. Für die Anzeige erhält Apples Kartendienst den sichtbaren Kartenausschnitt und die üblichen Verbindungsdaten; die Strecke selbst wird auf dem Gerät gezeichnet.
- Der In-App-Kauf läuft über den App Store; FITgap liest nur den Kaufstatus über StoreKit. Der Zähler der kostenlosen Aktivitäten liegt im lokalen Schlüsselbund.
- Trennen entfernt die lokale Sitzung; die Freigabe beim Anbieter bleibt bestehen, nur bei Hammerhead und Dropbox widerruft FITgap sie. Heruntergeladene Dateien bleiben erhalten.

Siehe die vollständige [Datenschutzerklärung](https://florianwildt.github.io/fitgap/privacy/).

## Projektstruktur

| Pfad | Inhalt |
|---|---|
| `App/` | SwiftUI-App, Lokalisierung (`de.lproj`, `en.lproj`), Assets |
| `Sources/FITgapCore/` | Anbieterzugriff, Schlüsselbund, Speicher, FIT-Kennzahlenleser, Demo-Daten |
| `Sources/FITgapProbe/`, `Sources/WahooProbe/` | Kleine macOS-Kommandozeilenclients für API-Experimente |
| `Tests/`, `AppTests/`, `AppUITests/` | Paket-, iOS- und UI-Tests |
| `scripts/` | Hilfsskripte, z. B. `generate-demo-fit.py` für die Demo-Dateien |
| `Assets/` | Marken- und App-Store-Grafiken |
| `docs/` | Projektwebsite (GitHub Pages) |

Die mitgelieferten Demo-FITs enthalten keine echten GPS-Positionen. Zwei sind synthetische virtuelle Fahrten auf erfundenen Runden im offenen Südpazifik; die dritte ist eine echte Zwift-Fahrt des Entwicklers, reduziert auf die Messreihen, mit erfundenem Datum und Positionen in der Spielwelt. Sie wurden mit Garmins offiziellem Python-FIT-SDK erzeugt, das nur ein Entwicklungswerkzeug und keine App-Abhängigkeit ist.

## Mitwirken

Issues und Pull Requests sind willkommen. Mit dem Einreichen eines Beitrags stimmst du zu, dass er unter der Apache License 2.0 steht (Abschnitt 5 der Lizenz). Bitte Änderungen fokussiert halten und den vorhandenen Stil beibehalten.

## Lizenz

Lizenziert unter der [Apache License 2.0](LICENSE). Der Name **FITgap**, das Logo und das App-Symbol sind nicht von der Lizenz erfasst und dürfen nicht zur Kennzeichnung veränderter Versionen oder abgeleiteter Apps verwendet werden; siehe [NOTICE](NOTICE).

Die App-Store-Version ist eine bequeme Fassung desselben Quellcodes, kostenlos für bis zu 10 Aktivitäten, mit einmaligem In-App-Kauf für mehr. Du kannst die App jederzeit selbst bauen; aus Xcode auf ein Gerät installierte Builds sind nicht begrenzt. Das Schema-Argument `-purchaseTesting YES` (standardmäßig aus) behält die Grenze, um den Kauf auszuprobieren.

FITgap ist ein unabhängiges Projekt und steht in keiner Verbindung zu Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu, Garmin oder HealthFit und wird von diesen nicht empfohlen.
