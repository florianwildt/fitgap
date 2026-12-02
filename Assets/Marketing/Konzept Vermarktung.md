# Konzept: FITgap bewerben – Arbeit bei Claude, kaum Kosten

Stand: 2. Dezember 2026, App-Version 0.4.1. Ab 4.12.2026 ist die App kostenlos (10 Aktivitäten), danach Einmalkauf 2,99 €.

## Grundsätze

- **Claude macht die Arbeit:** Texte, Website, Bilder, Videos, Store-Metadaten, Code, Recherche, Auswertung. Alles liegt fertig zum Kopieren im Repo oder im Chat.
- **Du machst nur, was dein Konto braucht:** Einfügen in App Store Connect, Absenden von Posts und Mails, einmalige Freigaben. Ziel: **Startwoche ca. 1 Stunde, danach ca. 15 Minuten pro Woche.**
- **0 € Kosten.** Bezahlte Werbung nur optional und nach Rückfrage (siehe unten).
- **Kein Spam:** Nur dort posten, wo Eigenwerbung erlaubt ist, und vor allem bestehende Fragen hilfreich beantworten. Claude prüft vor jedem Post die Regeln des Forums.

## Zielgruppe und Botschaft

Radfahrer und Indoor-Fahrer mit iPhone, die Wahoo, Zwift, MyWhoosh, Hammerhead/Karoo oder intervals.icu nutzen und deren Trainings unvollständig, doppelt oder gar nicht in Apple Health landen. Sie suchen aktiv nach „Zwift Apple Health“, „Wahoo Apple Health duplicate“ usw.

> **Deine Fahrten von Wahoo, Zwift & Co. – vollständig in Apple Health. Ohne Duplikate. Kostenlos testen.**

Zusatzargumente je nach Kanal: Open Source und ohne Backend (Datenschutz-/Tech-Publikum), Jahresstatistik mit Zielen (Dezember/Januar), kein Abo.

## Maßnahmen nach Wirkung pro Aufwand

| # | Maßnahme | Claude macht | Du machst | Kosten |
|---|---|---|---|---|
| 1 | **Store-Seite optimieren (ASO)** | Keywords ohne Doppelungen, Werbetexte je Saison ([Store-Texte](Store-Texte%20Vermarktung.md)) | Einfügen in App Store Connect, ca. 10 min | 0 € |
| 2 | **Bewertungen einholen** | Native Bewertungsabfrage nach erfolgreichem Health-Export (Code, nächstes Release) | nichts | 0 € |
| 3 | **Website als Suchmaschinen-Einstieg** | Hilfeseiten je Quelle, Sitemap, Metadaten, Presseseite; Commit und Push | optional Search Console bestätigen, ca. 5 min | 0 € |
| 4 | **Bestehende Fragen beantworten** | Threads zu „Zwift/Wahoo/MyWhoosh → Apple Health“ finden, hilfreiche Antworten entwerfen | Antworten absenden, ca. 15 min/Woche | 0 € |
| 5 | **Start-Posts in Communities** | Je Community eigener Post (DE/EN), passend zu deren Regeln | Absenden, ca. 20 min einmalig | 0 € |
| 6 | **Apple selbst nutzen** | Featuring-Nominierung, In-App-Event „Jahresrückblick“, eigene Produktseiten | Einreichen in App Store Connect, ca. 15 min | 0 € |
| 7 | **Presse und Listen** | Pressemail und Presseseite, Eintrag in Open-Source-Listen | Mails senden, Pull Request freigeben, ca. 15 min | 0 € |
| 8 | **Video** | laut [Konzept App-Video](../AppStore/Video/Konzept%20App-Video.md) | Upload, ca. 10 min | 0 € |

### 1. Store-Seite (ASO)

- **Keywords entrümpeln:** „FIT“, „Health“ und „Apple“ stehen schon in Name/Untertitel und zählen in den Keywords nicht zusätzlich. Die frei werdenden Bytes bekommen Begriffe, nach denen gesucht wird und die die App wirklich abdeckt, z. B. `Karoo,ELEMNT,Rouvy,Indoor,Training`.
- **Werbetext** (ohne Review änderbar) zum Start: „Jetzt kostenlos …“; im Dezember auf Jahresstatistik, ab Januar auf Indoor-Saison drehen.
- **Keine zusätzlichen Sprachfassungen nur für Keywords:** Eine eigene Fassung Englisch (UK) brächte weitere Keyword-Bytes, würde aber in Großbritannien die Keywords der US-Fassung ersetzen. Apple dokumentiert die Zuordnung nicht vollständig; das Risiko für einen wichtigen Radmarkt überwiegt. Weitere Sprachen nur zusammen mit einer echten Übersetzung (Phase 2).
- **Später (Phase 2):** App-Oberfläche auf Französisch, Spanisch, Italienisch, Niederländisch übersetzen (große Rad- und Zwift-Märkte). Ganz bei Claude, braucht nur ein Release.

### 2. Bewertungen

Bewertungen sind für eine neue App der stärkste Ranking- und Vertrauensfaktor. Claude baut die native SwiftUI-Abfrage (`requestReview`) ein, z. B. nach dem dritten erfolgreichen Health-Export. iOS zeigt sie höchstens dreimal pro Jahr; kein eigener Dialog, kein Hinweistext.

### 3. Website (GitHub Pages)

- Je eine kurze Hilfeseite pro Suchanfrage, DE/EN: „Zwift-Fahrten in Apple Health“, „Wahoo ELEMNT …“, „MyWhoosh …“, „Hammerhead Karoo …“, „intervals.icu …“, „Doppelte Trainings in Apple Health vermeiden“. Jeweils Problem, Lösung in 3 Schritten, Screenshot, App-Store-Link.
- Technik: `sitemap.xml`, strukturierte Daten (`SoftwareApplication`), absolute `og:image`-URL. Eine `robots.txt` wirkt nur im Wurzelverzeichnis der Domain und entfällt; die Sitemap meldest du optional über die Search Console an. Seiten erzeugt [build-guides.py](../../scripts/site/build-guides.py).
- **Presseseite** `/press/` mit Kurztext, Fakten, Logo, Screenshots, Video.
- Optional: Google Search Console. Claude legt die Bestätigungsdatei an, du klickst einmal auf „Bestätigen“.

### 4. Bestehende Fragen beantworten (der wichtigste Dauerkanal)

Viele Nutzer haben das Problem schon öffentlich beschrieben. Eine hilfreiche Antwort mit Link wirkt dauerhaft und wird gefunden.

- Claude sucht monatlich (auf Wunsch als geplante Aufgabe) neue und gut platzierte Threads, z. B. im intervals.icu-Forum, in Zwift-, Wahoo- und MyWhoosh-Foren, auf Reddit (r/Zwift, r/wahoofitness, r/AppleWatchFitness, r/intervalsicu), bei Rennrad-News und MTB-News.
- Ergebnis: eine Liste mit Link, Kurzinfo und fertiger Antwort in der Sprache des Threads. Antworten lösen zuerst das Problem und nennen FITgap als eine Möglichkeit, mit offenem Hinweis, dass du der Entwickler bist.
- Du öffnest die Links und sendest ab. Kein automatisches Posten.

### 5. Start-Posts

Ein Post je Community, zugeschnitten statt Massenpost, verteilt über die Startwoche:

- **intervals.icu-Forum** (Bereich für Drittanbieter-Apps): Integration vorstellen.
- **Reddit:** r/Zwift, r/wahoofitness, r/iOSapps, r/opensource – jeweils nur, wenn die Regeln Eigenwerbung erlauben (prüft Claude).
- **Deutschsprachig:** Rennrad-News-Forum (Bereich Apps/Software), ggf. MTB-News.
- **Open-Source-Publikum:** „Show HN“ auf Hacker News, Mastodon (iOS-/Swift-Hashtags). Bringt eher GitHub-Sterne und Mitwirkende als Käufe.

### 6. Apple-eigene Werkzeuge (kostenlos)

- **Featuring-Nominierung** in App Store Connect: Claude schreibt den Text (Gratis-Start, Open Source, iPhone Duo, Health-Export).
- **In-App-Event** „Jahresrückblick 2026“ (ca. 10.12.–10.1.) zur Jahresstatistik mit Zielen. Erscheint in Suche und Produktseite. Claude erstellt Texte und Eventbild. Apple prüft Events; ob eine bestehende Funktion als Event akzeptiert wird, ist nicht sicher.
- **Eigene Produktseiten:** z. B. „Zwift → Apple Health“ mit passenden Screenshots, verlinkt aus Zwift-Posts. Bilder über den Skill `/app-store-previews`.

### 7. Presse und Listen

- Kurze Pressemail (DE/EN) an Blogs, die kostenlose/neue Apps vorstellen, z. B. appgefahren, iPhone-Ticker, Apfeltalk, sowie an Zwift Insider. Claude prüft vorher Kontaktwege und Themenpassung.
- Eintrag in die Liste „open-source-ios-apps“ auf GitHub und bei AlternativeTo. Claude bereitet den Pull Request vor und öffnet ihn nach deinem OK.
- Kurze Mail an intervals.icu, Hammerhead und MyWhoosh mit der Bitte um Aufnahme in deren App-/Partnerlisten, falls vorhanden.

## Zeitplan

| Zeitraum | Fokus |
|---|---|
| **2.–4.12.** | Website-Seiten und Presseseite (Claude, ohne dich), Store-Texte vorbereiten |
| **ab 4.12. (gratis)** | Werbetext und Keywords einfügen, Featuring-Nominierung, Start-Posts verteilt über eine Woche |
| **Dezember** | In-App-Event Jahresrückblick, Pressemails, Antworten auf bestehende Threads |
| **Januar–März** | Indoor-Saison: Zwift/MyWhoosh betonen, Video, eigene Produktseite für Zwift, nächstes Release mit Bewertungsabfrage |
| **laufend** | monatliche Thread-Liste von Claude, 15 min/Woche für dich |

## Messung

- **Kampagnenlinks** je Kanal (`https://apps.apple.com/app/apple-store/id6825090575?pt=<Anbieter-Token>&ct=<kanal>&mt=8`). Den Anbieter-Token liest du einmal in App Store Connect › Analytics ab (kein Geheimnis); Claude erzeugt daraus alle Links.
- Auswertung in App Store Connect › Analytics: Impressionen, Seitenaufrufe, Downloads, Käufe je Quelle. Nach 4 Wochen streicht Claude Kanäle ohne Wirkung.
- Optional später: Zugriff für Claude über die App Store Connect API (Analytics-Berichte), dann ohne dich. Braucht einen API-Schlüssel, den nur du anlegst.

## Optionale Kosten (derzeit nicht empfohlen)

**Apple Ads (Suchanzeigen):** frei wählbares Budget. Rechnung: 2,99 € abzüglich 19 % MwSt. und 15 % Apple-Provision ergibt ca. 2,14 € pro Kauf. Kaufen etwa 15 % der Installierenden, darf eine Installation höchstens ca. 0,32 € kosten. Das ist für Suchbegriffe wie „Zwift“ unwahrscheinlich. Erst sinnvoll, wenn Analytics eine hohe Kaufquote zeigt; dann ein Test mit kleinem Monatsbudget nach Rückfrage.

Nicht nötig: Agenturen, Influencer, Product Hunt, bezahlte Pressedienste.

## Grenzen

- Claude kann nicht in deinem Namen posten, mailen oder in App Store Connect einreichen; dafür bleiben die kurzen Schritte bei dir.
- Reichweite in Foren hängt von Regeln und Moderation ab; Eigenwerbung wird teils entfernt.
- Wirkung von ASO und Featuring ist nicht planbar; nur die Analytics zeigen, was trägt.
