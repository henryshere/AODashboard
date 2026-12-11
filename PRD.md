# AODashboard — Product Requirements Document

Version 0.10 · 2026-12-06
Product owner: Henry

## Change log

- 0.10 (2026-12-06): Sensor set cut to eight keys, each with its own caption; outdoor readings fetched by the iPad straight from Open-Meteo (GPS fix, device time zone as fallback); demo source deleted and a failure never keeps the last value; day/night follows the real sunrise and sunset; tile picker removed.
- 0.9 (2026-12-06): Digits move to fixed advance slots; no drift for any digit combination.
- 0.8 (2026-12-05): Landscape rotates the composition (card left, tile column right).
- 0.7 (2026-12-05): Outdoor humidity caption shows the city; single-tap flip; badge glow breathing; all four orientations.
- 0.6 (2026-12-01): Ambient-glow redesign: gradient page, card highlight and shadow, floating seconds badge, tile halos and caption row.
- 0.5 (2026-11-29): HomeKit dropped in favour of a Mac HTTP bridge; default tiles switch to outdoor readings.
- 0.4 (2026-11-27): 30 s indoor refresh, Open-Meteo outdoor data, brightness modes, 3 × 4 picker, offline status line, zero-padded hours.
- 0.3 (2026-11-27): 736 × 801 clock card, 480 pt numerals, 160 pt badge.
- 0.2 (2026-11-26): Palettes, sun-based appearance, settings via long press on the clock.
- 0.1 (2026-11-26): Initial draft.
## 1. Summary

A single-screen, always-on environment dashboard for a wall-mounted iPad mini 2 in every orientation. A bordered clock card dominates the upper area and four tiles sit beneath it. Outdoor readings come straight from Open-Meteo, located by the iPad's own GPS; indoor readings are meant to come from a Mac-hosted bridge for 米家/Homebridge, which is not implemented yet. Day/night appearance follows the real sunrise and sunset of the located city, with a fixed-time fallback. A tile whose source cannot be reached shows `--` on a red glow — the screen never shows an invented or stale number.

## 2. Goals

- Glanceable time and four readings within one second.
- Zero-touch operation: automatic refresh, appearance switching, brightness.
- No invented data: a tile whose source cannot be reached shows `--` on a red glow, never a stale or simulated value.
- Reliable on iPadOS 12.5.8 with no modern-API assumptions.

## 3. Non-functional

- Cold launch ≤ 2 s; memory ≤ 100 MB; 1 s clock without layout shift; no blurs/heavy shadows except the four halo shadows; offline resilience; correct at 1×/2×.
- No simulated data anywhere in the app; a failed location fix must not block launch or the clock.

## 4. Non-goals

- Historical charts or export; notifications; cloud sync; App Store distribution; localization beyond Simplified Chinese.
- Native HomeKit access (see section 9.1).

## 5. Target devices

- iPad mini 2 (iPad4,6), A7, 1 GB, iPadOS 12.5.8 (16H88); cellular model with built-in GPS.
- CoreLocation, CLGeocoder and URLSession are all available on this OS; TLS to Open-Meteo was verified on the device.
- UIKit + Core Graphics, iOS 12.0, Swift 5, 768 × 1024 portrait.
- No SwiftUI/SwiftData/Swift Charts/async-await/SF Symbols/UIScene/diffable data sources.
- No Xcode on-device debugging (no iOS 12 developer disk image); logs via `idevicesyslog`.

## 6. Layout

Sizes and coordinates live in 6.1; requirement rows describe rules only, so adapting to another device means editing that one table.

### 6.1 Parameters for the current target (iPad mini 2, 768 × 1024)

| Parameter | Portrait | Landscape |
|---|---|---|
| Page margin | 16 pt | 16 pt |
| Clock card | 736 × 801 at (16, 16), radius 24, 1 pt border | 801 × 736 at (16, 16); all width beyond the tile column goes to the card |
| Tile | 175 × 175, radius 22, padding 20 | same |
| Tile gap | 12 pt | 12 pt |
| Tile placement | one row under the card, top edge y = 833 | one column on the right, x 833–1008, 16 pt top and bottom |
| Numeral font | Futura Medium 420 pt | same |
| Digit slot | one advance slot per digit, slot width 259.2 pt, 30 pt between slots (row width 548.4 pt), row centred | the two advance boxes pinned either side of a 220 pt channel centred on the card |
| Row centres | y = 191.25 / 612.25 | y = 180 / 556 |
| Seconds | SF monospaced digits, light, 100 pt; badge 160 pt at (384, 416.5) | badge inside the channel |
| Tile text | title / unit / caption 13 pt; value 64 pt tabular | same |
| Halo | 1.5 pt ring; glow radius 22 pt, 38% at night, 30% in day | same |

### 6.2 Clock card

| ID | Requirement |
|---|---|
| R-L-01 | Portrait, upside-down and both landscape orientations are supported, and numerals always render horizontally. Portrait and upside-down stack the card above a tile row; landscape rotates the composition (card left, tile column pinned to the right edge) and keeps hour and minute on two centred lines with the badge between them. Sizes in 6.1. |
| R-L-02 | Card radius 24, 1 pt border, page margin on all sides; size in 6.1. |
| R-L-03 | Hour and minute sit on separate centred lines, 24-hour, zero-padded, Futura Medium. Each digit is its own label in a fixed advance slot: the slots never move, only the ink inside a slot changes. Slot width and gap in 6.1. |
| R-L-04 | Each digit label is centred vertically on its row; row positions in 6.1. |
| R-L-05 | Seconds use tabular digits inside a floating badge; size and position in 6.1. |
| R-L-06 | The badge is drawn in front of the numerals and never covers a digit for any digit combination: in portrait through the gap between the two rows, in landscape through the channel between the two advance boxes of a row. |
| R-L-07 | Badge fill one step lighter than the card; 1 pt accent ring at 55% night / 45% day; plus a 6 pt fill-coloured outline and an outer glow for a floating-disc feel. Palettes in 8.2. |
| R-L-08 | The badge glow breathes: 12 cycles per minute (5 s period), opacity oscillating 60%–100% of the palette value, as a cheap opacity animation on the glow layer. |
| R-L-09 | No caption, date, footer or other chrome on the clock card. |
| R-L-10 | No halo on the clock card. |

### 6.3 Tiles

| ID | Requirement |
|---|---|
| R-T-01 | Four equal tiles, radius 22, 20 pt inner padding; sizes and gaps in 6.1. |
| R-T-02 | Top line: 6 pt status dot and title on the left, unit on the right, size in 6.1; the unit is darker than the title; the dot glows 8 pt in the halo colour. |
| R-T-03 | Value horizontally and vertically centred, tabular digits. A tile whose source is offline, or whose own reading is missing, shows `--`; no stale or placeholder number is ever drawn. |
| R-T-04 | Bottom caption row, size in 6.1. Each of the eight keys has one: outdoor and indoor temperature show today's high and low; outdoor humidity shows the located city; indoor humidity shows today's high and low; outdoor PM2.5 shows wind direction and Beaufort scale; indoor PM2.5 shows today's peak; outdoor pressure shows the current UV level; indoor CO₂ shows today's peak. A missing caption metric renders as `--`; a tile whose source is offline or whose reading is missing shows no caption at all. |
| R-T-05 | Indoor sources get a green halo, outdoor sources a blue one; a tile whose source is offline or whose reading is missing gets a red halo that replaces the indoor/outdoor colour rather than layering on it. |
| R-T-06 | Halo = 1.5 pt ring at 55% night / 45% day plus a soft path-based glow; radius and opacity in 6.1. |
| R-T-07 | Halo colours: indoor `#34D399`, outdoor `#60A5FA`, failure `#F87171` at night and `#DC2626` in day. |

Mockups and captures: `docs/mockups/redesign/redesign_a_futura_night.png`, `docs/mockups/redesign/redesign_a_futura_day.png` (source `Tools/mockup_a_ambient.html`).
## 7. Interaction

| ID | Requirement |
|---|---|
| R-I-01 | Single tap on a tile flips it (3D flip, 0.4 s) to its paired key: temperature, humidity and PM2.5 switch between indoor and outdoor; 室内CO₂ and 室外气压 switch to each other, the pairing of the two leftover keys that keeps all eight keys reachable. A flip that would duplicate a key already on another tile is ignored. The assignment persists. |
| R-I-02 | 1.5 s long press on the clock card opens settings. |
| R-I-03 | Outdoor data refreshes every 10 minutes together with a one-shot GPS fix, and immediately when the calendar day rolls over so the new day's sunrise and sunset do not wait for the next poll. Indoor data would poll the Mac bridge every 30 s; that client does not exist yet. |
| R-I-04 | 1.2 s long press on a tile refreshes every source immediately (outdoor Open-Meteo plus a fresh GPS fix, and the indoor bridge once it exists), not just that tile's source. Holding shows pressed feedback on the pressed tile only: after 0.3 s its halo brightens and the tile scales to 0.97 until the finger lifts, so a short tap is unaffected. When the new values land all four tiles play an update effect, the first two a flash and the last two a halo pulse, each 0.6 s. A tile whose source is still unreachable stays in the failure state afterwards. A long press while a refresh is already running is ignored, and so is a long press in timer mode, where the tiles are timer controls. |

Sensor keys (8): 室内温度 室内湿度 室内PM2.5 室内CO₂ · 室外温度 室外湿度 室外PM2.5 室外气压.

Default tiles: 室外温度, 室外湿度, 室外PM2.5, 室外气压.

A tile changes by tapping it. Settings will later carry the ability to choose which key a tile shows (backlog 34); the candidate set is open (OQ-06).
## 8. Display and kiosk behaviour

How the device presents itself with nobody touching it: always-on behaviour, brightness, and the day/night appearance.

### 8.1 Display behaviour

| ID | Requirement |
|---|---|
| R-K-01 | Idle timer disabled while foregrounded. |
| R-K-02 | Brightness Auto or Schedule. |
| R-K-03 | Auto: the app never changes brightness. Schedule: the app sets brightness by band. |
| R-K-04 | Bands: 01–06 8%, 06–09 50%, 09–16 100%, 16–01 75%; 8% floor; editable; previous brightness restored on background. |
| R-K-05 | Schedule determinism requires Auto-Brightness to be off in iPad Settings; the app cannot detect or toggle it. |
| R-A-01 | Day and night appearances. |
| R-A-02 | Auto follows the real sunrise and sunset of the located city, taken from the Open-Meteo `daily.sunrise` / `daily.sunset` fields of the last successful outdoor fetch and cached in `NSUserDefaults`. |
| R-A-03 | Falls back to 06:00/18:00 when no sunrise/sunset is known (no fix yet, the outdoor fetch failed with nothing cached, or the cached pair belongs to an earlier day). |
| R-A-04 | Crossfade allowed; no heavy animation. |

### 8.2 Palettes

Night palette: page gradient `#04060B`→`#0B111D` (top→bottom), card `#0C1220`, tile `#111827`, card border `rgba(255,255,255,0.07)`, numerals `#F5F7FA`, title `#7E8FA6`, unit `#64748B`, accent `#2DD4BF`, failure `#F87171`, badge fill `#131C2C`, ring `rgba(45,212,191,0.55)`, badge glow `rgba(45,212,191,0.28)`. Clock card: inset 1 pt top highlight `rgba(255,255,255,0.05)` + depth shadow `0 18 48 rgba(0,0,0,0.28)`.

Day palette: page gradient `#F7F2E8`→`#ECE5D6`, card `#FCFAF4`, tile `#FFFFFF`, card border `rgba(20,24,31,0.09)`, numerals `#14181F`, title `#79838F`, unit `#4B5563`, accent `#0F766E`, failure `#DC2626`, badge fill `#FFFFFF`, ring `rgba(15,118,110,0.50)`, badge glow `rgba(15,118,110,0.18)`. Clock card: inset 1 pt top highlight `rgba(255,255,255,0.85)` + depth shadow `0 12 32 rgba(84,70,46,0.14)`.

## 9. Data architecture

### 9.1 Why not HomeKit

HomeKit requires the HomeKit entitlement. Free Personal Team provisioning — the basis of the current Sideloadly install flow — does not include it; a paid Apple Developer Program membership and a provisioning profile with HomeKit would be required, along with Apple Configurator installation (Xcode 16 cannot install on iOS 12). Additionally, no HomeKit devices or bridge exist yet. HomeKit is therefore out of scope for this release.

### 9.2 Indoor: Mac bridge (not implemented)

A small HTTP service on this Mac is meant to expose the indoor readings the iPad cannot obtain by itself (米家 / Homebridge). It is **not implemented**: there is no bridge script in the repository and no client in the app, so every indoor tile stays in the failure state until this lands. Outdoor data does not go through the bridge.

```
GET http://<mac>:8787/environment
Authorization: Bearer <optional token>

{
  "indoor":  { "temperature": 24.1, "humidity": 51, "pm25": 26,
               "co2": 640,
               "temp_high": 26.4, "temp_low": 22.8,
               "humidity_high": 58, "humidity_low": 44,
               "pm25_max": 31, "co2_max": 890 },
  "updated": "2026-11-29T22:46:00+08:00"
}
```

- All fields optional except `updated`; a missing metric renders as `--`.
- `temp_high`/`temp_low`, `humidity_high`/`humidity_low`, `pm25_max` and `co2_max` are that location's daily extremes so far today; they feed the indoor captions in R-T-04.
- Planned refresh: the app polls every 30 s. A failure never keeps the last successful values — the indoor tiles go straight to `--` on a red glow (R-T-03, R-T-05).

### 9.3 Outdoor: direct Open-Meteo

The iPad requests Open-Meteo itself over HTTPS; no Mac is involved. Verified on the device: both endpoints return JSON on iPadOS 12.5.8.

- Forecast: `https://api.open-meteo.com/v1/forecast?latitude=…&longitude=…&current=temperature_2m,relative_humidity_2m,surface_pressure,wind_direction_10m,wind_speed_10m,uv_index&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto`
- Air quality: `https://air-quality-api.open-meteo.com/v1/air-quality?latitude=…&longitude=…&current=pm2_5&timezone=auto`
- Mapping: `temperature_2m` → 室外温度, `relative_humidity_2m` → 室外湿度, `surface_pressure` → 室外气压, `pm2_5` → 室外PM2.5.
- `daily.temperature_2m_max` / `_min` (first element = today) feed the 室外温度 caption; `wind_direction_10m` (degrees) maps to the eight Chinese compass names; `wind_speed_10m` (km/h) is converted to a Beaufort level and both feed the 室外PM2.5 caption; `uv_index` maps to 低/中等/高/很高/极高 and feeds the 室外气压 caption.
- `daily.sunrise` / `daily.sunset` are local-time strings parsed with the response's `utc_offset_seconds`; they drive R-A-02.
- Upstream cadence: current conditions update every 15 minutes and air quality hourly, so the app polls every 10 minutes (R-I-03). The free tier allows 10,000 calls/day and 600/minute.
- Failure: a failed forecast request marks the whole outdoor source offline (`--` + red glow). A failed air-quality request leaves only 室外PM2.5 without a reading — that tile goes red with `--` (R-T-03, R-T-05) while the rest of the outdoor readings stay valid.

- Attribution: the app credits Open-Meteo.com as the source of the weather data.

### 9.4 Location and city

- `CLLocationManager` with `desiredAccuracy = kCLLocationAccuracyHundredMeters` and a one-shot `requestLocation()` per refresh; the app never tracks continuously and declares no background location mode.
- Authorisation is `WhenInUse` and `NSLocationWhenInUseUsageDescription` is declared, so the first launch shows the system prompt and someone has to tap Allow once. The usage description states that location is used only for local weather and sunrise/sunset.
- `CLGeocoder` reverse-geocodes the fix into `城市·区县` (e.g. `上海·浦东`); it is rate limited, so the lookup only repeats when the fix has moved more than 1 km.
- The last good coordinate, city and sunrise/sunset pair are cached in `NSUserDefaults`, so a failed fix still allows a weather request and a correct appearance.
- A failed fix with nothing cached falls back to the device time zone: `LocationProvider.timezoneFallback()` maps `TimeZone.current.identifier` to an approximate coordinate and a city name (22 common zones) and requests weather for it. The fallback coordinate and city are never written to the cache, so a later real fix replaces them; while the fallback is in use the city caption shows the time zone city (e.g. `上海`).
- An unlisted time zone has no fallback: the outdoor source is unreachable, outdoor tiles show `--` on a red glow and the appearance falls back to R-A-03.

### 9.5 Sunrise and sunset

Day/night uses the `daily.sunrise` / `daily.sunset` values of the last successful outdoor fetch (R-A-02), cached so a later failure does not change the appearance. No separate solar calculation is used.

### 9.6 Status and formatting

- Offline line: shown only when a source that is actually displayed on a tile is offline, e.g. `室外数据离线 · 上次更新 HH:mm` or `室内、室外数据离线`. The time is the last successful outdoor fetch and is omitted when there has never been one.
- Temperature 1 decimal; all other keys integers. Units: °C, %, µg/m³, ppm, hPa.
- Nothing on screen is simulated: there is no demo source.

## 10. Resolved decisions

Only what was chosen and what was given up; implementation details and measurements live in section 12.

| ID | Decision |
|---|---|
| D-01 | Settings open with a 1.5 s long press on the clock card; no always-visible button and no screen-edge gesture area (the screen stays free of chrome). |
| D-02 | Integration is a Mac HTTP bridge with a generic JSON contract; HomeKit given up (it needs a paid developer account and an entitlement). |
| D-03 | Offline state is a single line of text naming only the sources actually on screen; no alerts and no global warning. |
| D-04 | Two brightness modes: Auto (the app never touches system brightness) and Schedule (8/50/100/75%, 8% floor); ambient-light dimming given up. |
| D-05 | The indoor source waits for a Homebridge/米家 plugin; until then indoor keys stay reachable and show the failure state instead of being hidden. |
| D-06 | Single tap flips a tile to its paired key, with 室内CO₂ ↔ 室外气压 as the pairing of the two leftover keys; the picker modal given up. |
| D-07 | Digit alignment uses fixed advance slots; centring the whole row by advance width given up (it drifts off the badge in landscape), and so is pinning the inner ink edges (it pulls the outer edges apart). |
| D-08 | Outdoor data is fetched by the iPad straight from Open-Meteo; routing it through the Mac bridge given up. |
| D-09 | An offline source or a missing reading means a red glow and `--`; keeping the last successful value given up. |
| D-10 | City and sunrise/sunset come from the device GPS (reverse geocoding plus the Open-Meteo daily fields); ipwho.is and a local solar calculation given up. |
| D-11 | The demo source is deleted; filling gaps with simulated data given up. |
| D-12 | A failed fix with nothing cached falls back to the device time zone's city (coordinate and city name); going fully offline on a failed fix given up. |
| D-13 | The PRD does not describe the settings page's contents. The section was removed on purpose (2026-12-08); the implementation is the reference. Do not offer to restore it. |
| D-14 | The time zone fallback city name may be wrong for zones covering several cities (Asia/Shanghai shows 上海 in Beijing, Asia/Kolkata shows 加尔各答 in Mumbai). Accepted: the wall iPad is fixed in one place, so a possibly inaccurate city beats `--`. Do not raise this again. |

**Removed and not to be rebuilt: tile picker.** A full-screen modal opened by a 1.5 s long press on a tile: a 3 × 4 grid of the sensor keys (twelve at the time, eight since 0.10), the tile's current key highlighted, keys already used by another tile disabled, duplicates forbidden; tapping a key reassigned the tile, dismissed the sheet and persisted the assignment, and the tile showed pressed feedback during the hold. The modal shape itself was the wrong design and is not coming back; only "choose the key of a tile" survives, and it moves into settings (backlog 34).
## 11. Open questions

| ID | Question | Proposal / default |
|---|---|---|
| OQ-01 | Bridge authentication: none, fixed bearer, or shared secret? | A fixed bearer token typed into settings. |
| OQ-02 | What about a device without GPS (a Wi-Fi iPad)? | Fall back to the time zone; allow picking a city in settings if needed. |
| OQ-03 | Homebridge/米家 plugin and device mapping? | Decide after the bridge MVP. |
| OQ-04 | Schedule editor UI: time pickers or steppers? | Four rows: start time plus a brightness stepper. |
| OQ-05 | Indoor bridge: does the app poll, or does the bridge push? | Poll every 30 s first; pushing needs a listener on the iPad. |
| OQ-06 | Which keys may the per-tile selector in settings offer? For example two indoor temperatures from different rooms? | Only the eight keys, no duplicates, until the indoor bridge exists. |
## 12. Work pipeline & backlog

Status is only `todo` / `done`; the Verified column says where the item was checked. Implementation details and measurements live in 12.1.

| # | Task | Status | Verified |
|---|---|---|---|
| 1 | PRD v0.6 redesign spec | done | — |
| 2 | Pre-redesign unsigned IPA | done | device |
| 3 | Theme: gradient palettes, card border/highlight, badge glow | done | simulator |
| 4 | Dashboard: gradient background, clock card shadow/highlight | done | simulator |
| 5 | ClockView: 420 pt numerals, floating badge glow | done | simulator (measurements in 12.1) |
| 6 | TileView: status dot, corner radius, softened halo, caption row | done | simulator |
| 7 | EnvironmentData: snapshot model (outdoor high/low, wind, UV plus the six indoor daily-extreme fields) | done | simulator |
| 8 | Day/night captures against `docs/mockups/redesign/` | todo | device captures pending |
| 9 | Mac bridge (stdlib Python), indoor only | todo | — |
| 10 | App bridge client and settings (URL / token / connection test) | todo | — |
| 11 | Indoor readings through a Homebridge/米家 plugin | todo | — |
| 12 | Brightness schedule editor | todo | — |
| 13 | Outdoor humidity caption shows the GPS reverse-geocoded city | done | simulator (city came back empty; no real value seen) |
| 14 | Single-tap flip to the paired key (R-I-01), including 室内CO₂ ↔ 室外气压 | done | simulator (flip and persistence); the gesture itself unverified |
| 15 | Badge glow breathing, 12 cycles per minute (R-L-08) | done | simulator |
| 16 | All orientations plus the rotated landscape layout (R-L-01) | done | simulator (portrait, upside-down, landscape) |
| 17 | Tile failure state: red glow and `--` when the source is offline or the reading is missing | done | simulator (red glow and `--`); device pending |
| 18 | Clock card gestures: short tap toggles day/night, long press flips to an in-card settings face, long press again flips back | todo | — |
| 19 | Timer mode on the seconds badge | done | simulator (real taps + screenshots of every state); device pending |
| 20 | Friendly time rendering for 44 minutes / 44 seconds | todo | — |
| 21 | ClockView fixed advance slots (D-07, R-L-03/R-L-04/R-L-06) | done | simulator (measurements in 12.1) |
| 22 | Outdoor direct Open-Meteo client plus GPS location and reverse-geocoded city | done | simulator (real data fetched); device pending |
| 23 | Sunrise/sunset appearance, cached with the 06:00/18:00 fallback | done | simulator (only night observed); device pending |
| 24 | Demo source deleted; indoor tiles stay in the failure state until the bridge client exists | done | simulator |
| 25 | Picker removed from code and PRD | done | — |
| 26 | Long press (1.2 s) on a tile refreshes every source, with an update effect | done | simulator (real long press: the refresh landed and the flash and the pulse were captured in the night palette); device pending |
| 27 | Sensor set reduced to eight keys, each with its own caption rule (R-T-04) | done | simulator (caption layout) |
| 28 | Location fallback chain: fresh fix, cached coordinate, device time zone (9.4) | done | simulator (data fetched with no location permission and no cache) |
| 29 | Cross-day refresh; a stale sunrise/sunset pair counts as unknown (R-I-03, R-A-03) | done | unverified (the simulator cannot cross midnight) |
| 30 | Robustness: overlapping location requests dropped, brightness schedule re-applied on foreground | done | unverified |
| 31 | Settings page shows the reachability of each reading (small green / red dots) | todo | — |
| 32 | Brightness design review (conflict with system Auto-Brightness, whether the bands fit real use, manual override) | todo | — |
| 33 | Verify layout and readings against device screenshots | todo | — |
| 34 | Per-tile key selection inside settings (not a rebuilt picker modal) | todo | — |

### 12.1 Details and measurements

**5 / 21 - Digit slot measurements (simulator, iPad mini (A17 Pro)).** The advance of a Futura Medium 420 pt digit measures 259.2 pt; portrait slots are 30 pt apart with a row width of 548.4 pt; landscape pins the two advance boxes either side of a 220 pt channel. Digit ink spans 3.9–257.8 pt of the advance and never leaves its slot. Ink-to-badge clearance is 25.4–121.6 pt for every digit combination. Predicted and measured digit edges agree within 0.9 pt, and no ink falls inside the badge disc. Portrait row centres are y = 191.25 / 612.25, landscape y = 180 / 556.

**17 - Failure state.** When the source is offline or the reading is missing: the halo turns red (replacing the indoor/outdoor colour, not layering on it), the value renders `--`, the caption row is hidden entirely, and the offline line names only the sources actually on screen. The path where the forecast succeeds and the air-quality request fails cannot be produced on the simulator and is unverified.

**29 / 30 - Unverified.** Cross-day refresh and the stale-pair fallback need a real midnight; overlapping location requests and brightness re-application on foreground are timing behaviour that was not constructed.

**31 - Reachability dots.** Settings lists the eight keys with a 6 pt dot each: green = a source exists and the last fetch returned a reading, red = offline or no reading, grey = not connected yet. The data comes from the latest snapshot's `isOnline` and whether the key has a value.

**32 - Brightness review points.** The schedule conflicts with Auto-Brightness in iPad Settings, which the app can neither detect nor toggle (R-K-05). The four bands (01–06 8% / 06–09 50% / 09–16 100% / 16–01 75%) are defaults with no evidence that they fit real use. There is no manual override (for example a temporary full brightness), and no transition when a band changes.

**33 - Device screenshot checklist.** Clock slots and badge position in portrait and landscape; whether any caption is compressed or truncated (especially `最高 x µg/m³` and `高 x° · 低 y°`); tile and card margins; the position of the offline line; both palettes.

**34 - Per-tile key selection.** Settings offers a key per tile and keeps the rule that one key cannot appear twice; the long-press modal does not come back. The candidate set is open (OQ-06).

**18 - Clock card gestures.** Short tap on the clock card toggles day/night; a 1.5 s long press flips the card in place to a settings face, and a further long press flips back. The settings face is tentatively a radio group of external environment data sources plus a `时间友好` checkbox. Open points: how a manual tap coexists with the sun-driven appearance (R-A-02/R-A-03) — override until the next sun change, or a temporary preview; whether this replaces the modal settings sheet (R-I-02, D-01) or only changes its entry point; whether the settings sheet's items move onto the card face.

**19 - Timer mode.** Short tap on the seconds badge enters timer mode: the four environment tiles turn over (top-down page turn inside the tile) to `+10 秒`, `+1 分钟`, `+15 分钟` and a control tile whose green play triangle sits on a faint green disc. Option taps accumulate, capped at 99:59:59, and the duration is previewed on the clock card (hour and minute rows) and the seconds badge (seconds). Pressing the control tile starts the countdown; a short tap on the badge during preview leaves timer mode. During preview the digits and the badge ring fade to the steady orange `#D9822B`, the badge glow fades out and stops, and the tile halos become static orange; tiles neither flip nor show environment data. While counting down the clock card and badge show the real time again with breathing restored, tiles 1-3 show hours, minutes and seconds without title or caption, a colon fades in over each of the two seams between them (0.3 s), the control tile shows a red stop square on a faint red disc that stops the countdown on a tap, and the tile halos breathe orange on the same 5 s phase as the badge. A countdown that reaches zero keeps `00` on the three tiles and repeats a system alert sound until the control tile is tapped, which restores everything. Every cross-colour change fades the old colour out and the new one in, except a same-colour switch between static and breathing; tile content switches with a top-down page turn. A short tap on the badge does nothing while counting down or after the end, the clock card's own tap and long press are unchanged, and the countdown runs on an absolute end time so leaving the app does not pause it. Implemented in `TimerTileView.swift`, `FlipView.swift` and `TileSlotView.swift`. Built and exercised in the simulator with real synthesized taps and checked against a screenshot of every state in both the night and the day palette (idle, preview, accumulate, cancel, running, no reaction to a badge tap while running, finished, stop). Timer content draws the slot's own 22 pt rounded corners, so it no longer shows square corners over the rounded tile. Landscape was exercised the same way (right-hand tile column, a colon over each seam), and so was rotating the screen during preview and during the countdown: the layout switches, the preview total survives, taps still land, and the countdown keeps running on its absolute end time. Still unverified: the page-turn animation itself and the breathing phase between tile halo and badge (stills cannot show either), the alert sound, the 99:59:59 cap, and the device.

**20 - Friendly time.** When the minute or the second value is 44, the raw pair is not shown: the first `4` stays, and the second `4` either renders as `3` with a small `+1` at its top-right corner, or is replaced by a random fruit emoji. Open points: which rendering is the default (or random per occurrence); whether the rule covers only 44; size and position of the `+1` and the emoji against the 420 pt numeral and the 160 pt badge; whether hours are affected; whether R-L-03/R-L-06 still hold once a non-numeral glyph is in the row.

**26 - Long-press refresh.** A 1.2 s long press on a tile refreshes **every** source immediately (outdoor Open-Meteo plus a fresh GPS fix, and the indoor bridge once it exists), not just that tile's source, and plays an update effect when the new values land. Decided: a long press rather than a double tap, so it neither delays nor swallows the single-tap flip (R-I-01); the refresh runs alongside the 0.4 s flip transition and neither cancels the other; a refresh that fails turns the tile red with `--` exactly like a scheduled refresh (R-T-03, R-T-05, D-09). Pressed feedback: after 0.3 s of holding, the pressed tile's halo brightens (×1.7) and the tile scales to 0.97 until the finger lifts; a short tap never shows it. Update effect: **all four** tiles play one when the values land — the first two flash (a white overlay peaking at 20% over 0.6 s), the last two pulse their halo (shadow opacity ×2.2 and glow radius 11 → 20 pt over 0.6 s); the effect never changes a tile's state, so a tile whose source is still unreachable stays red with `--`. A long press while a refresh is already running is ignored (the manual flag plus `LocationProvider.isBusy`), and a long press in timer mode is ignored because the tiles are timer controls there. `refreshData` gained a completion callback so the effect plays when the values land rather than on release. Measured on the simulator: a refresh is one GPS fix plus two parallel Open-Meteo requests — about 1 s end to end when the fix is refused and the fallback location is used, and roughly 8-10 s when a real fix has to be awaited (observed for the launch refresh), so the ignore window can be that long. Still unverified: the pressed feedback (XCUITest cannot take a screenshot while a press is held), the flash in the day palette (a white overlay on a near-white tile can only lighten the digits; the white flash was reviewed and kept as chosen), the effect on top of the failure glow, and the device.
