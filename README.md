# FITgap

[Deutsch](README.de.md) · [Website](https://florianwildt.github.io/fitgap/) · [Privacy Policy](https://florianwildt.github.io/fitgap/privacy/en/)

![FITgap – Your rides from Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox and intervals.icu, straight into Apple Health](docs/assets/header-en.png)

FITgap is a small, open-source iPhone app that downloads your **original FIT files** from Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox and intervals.icu, or imports FIT files you open in it. It saves them to Apple Health with every metric, lap and route, without duplicates, or hands them unchanged to apps like [HealthFit](https://apps.apple.com/app/healthfit/id1202650514) through the native share sheet. Files are never converted or re-encoded.

- Requires iOS 17 or later, written in SwiftUI with native controls
- Light and dark mode, German and English interface (follows the iOS language, English as fallback)
- Two-column layout on wide displays such as the unfolded iPhone Duo and in landscape
- No backend, no tracking, no third-party dependencies

<p>
  <img src="docs/assets/shot-list-en.png" width="200" alt="Activity list">
  <img src="docs/assets/shot-detail-en.png" width="200" alt="Activity details">
  <img src="docs/assets/shot-duo-narrow-en.png" width="200" alt="iPhone Duo folded">
</p>
<p><img src="docs/assets/shot-duo-split-en.png" width="620" alt="Two-column layout on the unfolded iPhone Duo"></p>

## Features

- **Wahoo, Zwift, MyWhoosh, Hammerhead and intervals.icu:** Connect any of the accounts and load every activity with its original FIT file. Existing files are skipped on later syncs. Through intervals.icu, rides recorded on Garmin, COROS, Suunto, Polar and other devices are covered as well.
- **Dropbox:** Loads the FIT files that services such as Zwift, Wahoo ELEMNT, Karoo, Rouvy or TrainerRoad export automatically into `/Apps` in your Dropbox. Later syncs only fetch changes.
- **Import FIT files:** Open `.fit` files in FITgap from the Files app, Mail or another app, or pick several at once in the app, for example exports from Garmin, TrainerRoad, Rouvy, Bryton or Karoo, or files from iCloud Drive, Dropbox or Google Drive. ZIP archives are read directly, including archives inside archives such as a full Garmin account export; only the `.fit` files in them are imported. Invalid files are skipped and the rest continues; a summary lists them at the end. A file already in FITgap is not added twice. Imported activities take part in the duplicate check and the Apple Health export like any other source.
- **Duplicates:** When several sources deliver the same workout, the list shows only the copy with the most data streams and metrics; it is the one shared and saved to Health. The other copies stay stored and are listed in the details.
- **Share:** Hand one FIT or a multi-selection to the system share sheet, for example to HealthFit. Shared activities are marked in the list.
- **Apple Health:** Save activities as workouts with every record sample Health supports (heart rate, power, cadence, speed, running dynamics, distance, energy, swim lengths), laps, pauses, route and the session summary as metadata. Individually, by selection or automatically for new activities. Workouts already in Health, from FITgap or another app, are detected and skipped.
- **Details:** Distance, duration, average and maximum speed, heart rate, cadence, power, elevation and more, read locally from the FIT session summary. Charts show heart rate, power, cadence, speed and altitude over distance or time, with the altitude profile behind them and values on touch; with power data, the power distribution, the power curve and, if the FIT holds an FTP value, power zones are added. This also covers workouts from Apple Health.
- **Route map:** Rows and details show the recorded route on an Apple map, coloured by speed in soft pastel shades (coral slow, yellow average, mint fast) with start and finish; virtual rides from Zwift or MyWhoosh appear at the coordinates of their game world. Tap the map in the details to open it full screen and zoom in. Choose the map type, Standard or Satellite, under “Accounts” › “Map” or in the full-screen map. Activities without positions show no map.
- **Year statistics:** A separate tab sums up each year for all sports or one sport (cycling, running, swimming, walking, hiking, rowing, paddling, cross-country skiing, downhill skiing and snowboarding, strength training, yoga, fitness equipment; only sports with workouts appear): distance, time, elevation gain, activities, active days and energy, each compared with another year, for the current year up to the same date. Animated charts show the running total over the year and the monthly totals, optionally for up to five or all years side by side, the share of each sport and a calendar of active days. Year goals per sport and metric, for example cycling distance or elevation gain, show progress, a goal line in the year curve and a forecast to the year end; they are kept on the device. Bests of the year and of all years open their activity, and the longest streak lists its days. With permission, workouts from every app in Apple Health count too, for example from Apple Watch, while a workout that is also in FITgap counts once; missing distances and energy are summed from the Health samples. Steps and walking distance from Health appear as everyday movement with pages of their own: year goal, running total, months, calendar and bests.
- **Workouts from Apple Health:** Workouts that other apps saved to Health, for example Apple Watch, appear in the list with their route preview unless a FITgap activity covers the same time; “Apple Health” is a source in the filter. Their details show heart rate, power, cadence, speed, respiratory rate, steps or strokes, the route with photos, laps, pauses and device. “Share as FIT” builds a FIT file from the Health measurements with route, laps and pauses, for example for Strava or intervals.icu.
- **Access:** Under “Accounts” › “Access”, FITgap shows whether Apple Health and Photos access is still open, asks for it with one tap and opens Settings for access you already answered.
- **Photos:** With access to the photo library, the details show the photos taken during the activity. On the full-screen route map they appear as thumbnails at the place they were taken, or along the route by their capture time; photos close together stack until you zoom in. Tap a photo to view it in full size and swipe through the others.
- **Search and filters** across all downloaded activities: time period (last 7 or 30 days, last 12 months, this or last year), activity type and data source.
- **Files app:** Every downloaded FIT is also available under *On My iPhone › FITgap*.
- **Large archives:** Paged syncing with resume, respect for Wahoo and Dropbox rate limits, and cancellable downloads. On iOS 26 and later, a sync or Health export you started keeps running after you leave the app, with progress in the Dynamic Island.
- **Integrity:** Downloads are stored atomically and verified with SHA-256 before sharing.
- **Free to try:** FITgap is free for up to 10 activities, downloaded or imported, with every feature. A one-time in-app purchase loads and imports any number. Once counted, an activity stays counted, also after its file is deleted. Customers of the former paid app keep everything without buying again.
- **Rating:** After three workouts saved to Apple Health, FITgap asks for an App Store rating through the iOS dialog, at most once per version and never in demo mode; iOS decides whether it appears.
- **Demo mode:** Try the app without an account using three sample rides with routes, including the Apple Health export. Resetting or ending the demo removes the demo workouts from Health.
- **Diagnostics log:** *Accounts › Diagnostics › Share Diagnostics Log*, also below every notice in *Accounts* and on a data source's page, hands a local text file to the share sheet, for example to attach it to a support email. It holds launch timings (app version, device model, iOS version, number of activities), start and result of connections and syncs, shown errors with their error type and routes not saved to Apple Health (missing Workout Routes permission or a failed save); for a sign-in rejected by MyWhoosh or Zwift the reason the provider gave and the response's field names without values. No tokens, passwords or workout content. It is only written on the device and never sent automatically.

## Build and run

1. Open `FITgap.xcodeproj` in Xcode and select the **FITgap** scheme.
2. Under **Signing & Capabilities** choose your own team and, if needed, set your own unique bundle identifier.
3. Select a simulator or your iPhone and run.

Run the Swift package tests with:

```bash
swift test
```

The iOS keychain, sync lifecycle and UI tests are part of the Xcode scheme.

## Using your own accounts and API access

- **Wahoo** uses OAuth 2.0 with PKCE (`fitgap://oauth/wahoo`, scopes `user_read workouts_read`) and a public client ID, no client secret. The client ID is defined in `Sources/FITgapCore/WahooOAuth.swift`. If you build your own version, register your own application in the [Wahoo Cloud API](https://cloud-api.wahooligan.com/) portal and use its client ID and redirect URI.
- **Zwift** has no public API. FITgap uses unofficial interfaces with a public client ID, which Zwift may change or restrict at any time. Your password is only used transiently for sign-in and is never stored.
- **MyWhoosh** has no public API either. FITgap signs in with your email and password through the unofficial interface of the MyWhoosh apps and stores only the access token, your account ID (`WhooshId`) and a randomly generated device ID so that MyWhoosh can recognise the device at the next sign-in. No token refresh is known, so an expired session requires signing in again. FIT files are fetched through signed download links without the access token. MyWhoosh may change or restrict this interface at any time.
- **Hammerhead** uses its official API with OAuth 2.0 (scope `activity:read`). Hammerhead requires a client secret for every token request and offers no PKCE, so the app has to carry the secret. It never enters the repository: put it into `Config/Secrets.xcconfig` (copy `Config/Secrets.example.xcconfig`; Xcode Cloud writes it from the secret environment variable `HAMMERHEAD_CLIENT_SECRET` in `ci_scripts/ci_post_clone.sh`). At build time `scripts/hammerhead-secret.sh` masks it with a random key per build; masking only slows down extraction from the app. Without a secret the app builds normally and hides Hammerhead; archiving (TestFlight/App Store) stops with an error instead, unless `FITGAP_ALLOW_NO_HAMMERHEAD = YES` is set. Hammerhead only accepts http(s) redirects, so the registered redirect is the static page `docs/oauth/hammerhead/` on GitHub Pages, which hands code and state to `fitgap://oauth/hammerhead` without loading anything else. For your own version, create an API client in the Hammerhead Dashboard, register that page (or your own copy) as redirect and change the client ID in `Sources/FITgapCore/HammerheadOAuth.swift`.
- **Dropbox** uses the official API v2 with OAuth 2.0 and PKCE as a public client (redirect `db-<app key>://2/token`, the scheme Dropbox provides for mobile apps; `token_access_type=offline` for a refresh token), so there is no client secret. FITgap requests only `files.metadata.read` and `files.content.read`. An *App folder* app would need the least access, but it can only see its own folder under `/Apps`, while Zwift, Wahoo, Karoo and others write into their own folders there. So FITgap needs *Full Dropbox* access, kept read-only by these two scopes; it lists `/Apps` recursively, downloads only `.fit` files and checks each against the Dropbox content hash and the FIT header before storing it. The app key is set in `Sources/FITgapCore/DropboxOAuth.swift`; while it is empty, the app hides Dropbox. For your own version, create an app with *Scoped access* and *Full Dropbox* in the [Dropbox App Console](https://www.dropbox.com/developers/apps), enable the two scopes, allow public clients (PKCE) and enter its app key; the redirect follows from the key.
- **intervals.icu** uses its [official API](https://intervals.icu/api-docs.html) with your personal API key (HTTP Basic auth, user `API_KEY`) and athlete ID, both found under Settings › Developer Settings. There is no app registration and no client secret. FITgap downloads only the original upload (`/api/v1/activity/{id}/file`, gzip-compressed) and only when it is a FIT; activities imported from Strava and GPX or TCX originals are skipped. The key does not expire; regenerating it at intervals.icu ends FITgap's access.

## Privacy

- Access and refresh tokens and the intervals.icu API key are stored only in the local keychain (`WhenUnlockedThisDeviceOnly`, no iCloud sync).
- Activities and FIT files are stored on the device in `Application Support/FITgap/`. Nothing is sent to a server operated by the project.
- Apple Health access is optional and requested only when you first use a Health feature (saving, statistics, workout details or “Accounts” › “Access”), once for every value FITgap writes and reads. FITgap writes workouts and reads workouts, workout routes, heart rate, respiratory rate, power, cadence, speed, distances, active energy, steps and strokes to detect duplicates, calculate the year statistics, and show and export other apps' workouts as FIT, all on the device; no Health data leaves the device through FITgap unless you share a FIT yourself.
- Photo library access is optional. Photos are only read for display; FITgap neither copies them into its storage nor changes the library.
- Maps are drawn with Apple MapKit. To show the map, Apple's map service receives the visible map region and the usual connection data; the route itself is drawn on the device.
- The in-app purchase runs through the App Store; FITgap only reads the purchase status from StoreKit. The count of free activities stays in the local keychain.
- Disconnecting removes the local session; the authorisation at the provider remains, except for Hammerhead and Dropbox, where FITgap revokes it. Downloaded files remain.

See the full [Privacy Policy](https://florianwildt.github.io/fitgap/privacy/en/).

## Project layout

| Path | Contents |
|---|---|
| `App/` | SwiftUI app, localisation (`de.lproj`, `en.lproj`), assets |
| `Sources/FITgapCore/` | Provider access, keychain, storage, FIT summary reader, demo data |
| `Sources/FITgapProbe/`, `Sources/WahooProbe/` | Small macOS command-line clients for API experiments |
| `Tests/`, `AppTests/`, `AppUITests/` | Package, iOS and UI tests |
| `scripts/` | Helper scripts, e.g. `generate-demo-fit.py` for the demo files |
| `Assets/` | Brand and App Store artwork |
| `docs/` | Project website (GitHub Pages) |

The bundled demo FITs contain no real GPS positions. Two are synthetic virtual rides on made-up loops in the open South Pacific; the third is a real Zwift ride contributed by the developer, reduced to its measurement series, with a made-up date and positions in the game world. They were generated with Garmin's official Python FIT SDK, which is only a development tool and not an app dependency.

## Contributing

Issues and pull requests are welcome. By submitting a contribution you agree that it is licensed under the Apache License 2.0 (section 5 of the license). Please keep changes focused and match the existing code style.

## License

Licensed under the [Apache License 2.0](LICENSE). The name **FITgap**, the logo and the app icon are not covered by this license and may not be used to identify modified versions or derived apps; see [NOTICE](NOTICE).

The App Store version is a convenient build of this same source code, free for up to 10 activities with a one-time in-app purchase for more. You are free to build the app yourself; builds installed from Xcode on a device are not limited. The scheme argument `-purchaseTesting YES` (off by default) keeps the limit to try the purchase.

FITgap is an independent project and is not affiliated with or endorsed by Wahoo, Zwift, MyWhoosh, Hammerhead, Dropbox, intervals.icu, Garmin or HealthFit.
