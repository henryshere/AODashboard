# AODashboard — Product Requirements Document

Version 0.10 · 2026-12-06
Product owner: Henry

## Change log

- 0.10 (2026-12-06, amended): The sensor set is cut from twelve keys to eight — 室内温度/湿度/PM2.5/CO₂ and 室外温度/湿度/PM2.5/气压. 室内AQI, 室内气压, 室内TVOC and 室外AQI are removed along with the AQI conversion table; the default tiles become 室外温度/湿度/PM2.5/气压, and 室外气压 replaces the old AQI tile as the carrier of the UV caption. Every remaining key now has its own bottom caption (R-12b), indoor keys included, so the caption row is no longer outdoor-only.
- 0.10 (2026-12-06): Outdoor readings leave the bridge — the iPad asks Open-Meteo directly, located by its own GPS, and the Mac bridge is narrowed to indoor (米家/Homebridge) only, still unimplemented. The demo source is deleted, so no simulated value can reach the screen: a tile whose source is offline shows `--` on a red glow and keeps no stale value. The city comes from GPS reverse geocoding instead of the hard-coded 上海·浦东, and day/night follows the real sunrise and sunset of that city (cached, with the 06:00/18:00 band as fallback). The tile picker and its long-press gesture are removed; the behaviour is recorded in 17.1 (todo 18).
- 0.9 (2026-12-06): Clock digits move to fixed advance columns in every orientation (D-18). Portrait drops the single centred label with +30 pt tracking — that attribute re-enabled Futura's own kerning pairs and shifted whole rows by up to 67.3 pt — and gives each digit its own label in a fixed 259.2 pt slot, 30 pt apart. Landscape pins the two advance boxes to either side of the 220 pt channel instead of the inner ink edges. Slot positions are now identical for every digit combination; the residual misalignment is glyph ink only (at most 55.2 pt on a left edge and 96.2 pt on a right edge). Simulator check: predicted and measured digit edges agree within 0.9 pt, and no ink falls inside the seconds badge.
- 0.8 (2026-12-05): Landscape layout corrected — the composition rotates (clock card 801 × 736 at (16,16), tiles in a right-hand column 175 pt wide) and the two-line 420 pt clock is kept in every orientation; R-01's 992 × 559 single-line spec is withdrawn because 420 pt hour + minute need 1097 pt, wider than the 1024 pt screen. Humidity tiles gained the city caption, single-tap flip and badge breathing are implemented. In landscape the two digits of each row sit on either side of a 220 pt channel so the seconds badge covers no digit.
- 0.7 (2026-12-05): Outdoor humidity tile caption shows the current city; single-tap on a tile flips it to the indoor/outdoor counterpart; seconds-badge glow breathes at 12 cycles/minute; all four orientations supported with a landscape clock layout.
- 0.6 (2026-12-01): Ambient-glow redesign. Gradient page backgrounds; clock card gains inner highlight + depth shadow; seconds badge becomes a floating disc with outer glow; numeral font Futura Medium 420 pt with +30 pt tracking (centre compensated); tiles gain indoor/outdoor status dots, softer halos, and a bottom caption row (daily high/low on temperature tiles, wind direction/scale on PM2.5 tiles, UV level on AQI tiles); bridge schema extended with the corresponding optional fields.
- 0.5 (2026-11-29): HomeKit dropped (entitlement requires a paid Apple Developer Program and there are no HomeKit devices); integration route is a Mac-hosted HTTP bridge with a generic JSON contract; default tiles switch to outdoor readings; tile halos added (green indoor, blue outdoor); time-card halo removed; PRD aligned to the demo review build.
- 0.4 (2026-11-27): 30 s indoor refresh, Open-Meteo outdoor data, brightness modes, 3 × 4 picker, offline status line, zero-padded hours.
- 0.3 (2026-11-27): 736 × 801 clock card, 480 pt numerals, 76 pt gap, 160 pt front badge.
- 0.2 (2026-11-26): palettes, sun-based appearance, settings via long-press clock.
- 0.1 (2026-11-26): initial draft.

## 1. Summary

A single-screen, always-on environment dashboard for a wall-mounted iPad mini 2 in every orientation. A bordered clock card dominates the upper area and four tiles sit beneath it. Outdoor readings come straight from Open-Meteo, located by the iPad's own GPS; indoor readings are meant to come from a Mac-hosted bridge for 米家/Homebridge, which is not implemented yet. Day/night appearance follows the real sunrise and sunset of the located city, with a fixed-time fallback. A tile whose source cannot be reached shows `--` on a red glow — the screen never shows an invented or stale number.

## 2. Goals

- Glanceable time and four readings within one second.
- Zero-touch operation: automatic refresh, appearance switching, brightness.
- No invented data: a tile whose source cannot be reached shows `--` on a red glow, never a stale or simulated value.
- Reliable on iPadOS 12.5.8 with no modern-API assumptions.

## 3. Non-goals

- Historical charts or export; multiple rooms; notifications; cloud sync; App Store distribution; localization beyond Simplified Chinese.
- Native HomeKit access (see section 8.1).

## 4. Target device

- iPad mini 2 (iPad4,6), A7, 1 GB, iPadOS 12.5.8 (16H88); cellular model with built-in GPS.
- CoreLocation, CLGeocoder and URLSession are all available on this OS; TLS to Open-Meteo was verified on the device.
- UIKit + Core Graphics, iOS 12.0, Swift 5, 768 × 1024 portrait.
- No SwiftUI/SwiftData/Swift Charts/async-await/SF Symbols/UIScene/diffable data sources.
- No Xcode on-device debugging (no iOS 12 developer disk image); logs via `idevicesyslog`.

## 5. Layout

### 5.1 Outer rhythm

- Page margins 16 pt on all sides.
- Clock card 736 × 801 at (16, 16), radius 24, 1 pt border.
- 16 pt gap; four tiles 175 × 175, gaps 12, top 833, bottom 16.
- Landscape: clock card 801 × 736 at (16, 16); 16 pt gap; tile column 175 pt wide at x = 833, four 175 × 175 tiles with 12 pt gaps, top 16, bottom 16 (16 + 801 + 16 + 175 + 16 = 1024; 16 + 736 + 16 = 768). The tile column is pinned to the right edge and the card takes the remaining width, so the card is exactly 801 pt on the 1024 pt target and wider screens widen the card instead of leaving blank space.

### 5.2 Clock card

| ID | Requirement |
|---|---|
| R-01 | All orientations supported (portrait, upside-down, landscape left/right); numerals always render horizontally. Portrait and upside-down use the 736 × 801 card with the tile row beneath it. Landscape rotates the composition: clock card 801 × 736 at (16,16) (it absorbs any extra width on larger screens), tiles in a right-hand column 175 pt wide pinned to the right edge (x 833–1008 on the target) with 12 pt gaps; hour/minute stay on two centred lines at 420 pt with the badge between them. |
| R-02 | Card 736 × 801 at 16 pt margins, radius 24, 1 pt border. |
| R-03 | Hour/minute on separate centred lines, 24-hour, zero-padded, Futura Medium 420 pt. Each digit is its own label placed in a fixed advance column, so the slots never move and only the ink inside a slot changes with the digit. Portrait: the two slots of a row are 259.2 pt wide with a 30 pt gap (row width 548.4 pt), centred on the card. Landscape: the two advance boxes are pinned to either side of a 220 pt channel centred on the card. Futura's digit ink spans 3.9–257.8 pt of the 259.2 pt advance, so it never leaves its box. |
| R-04 | Glyph centres stay at y=191.25 / 612.25 (unchanged); each digit label is centred vertically on its row. In landscape (card height 736) the two rows sit at y = 180 / 556. |
| R-05 | Seconds 100 pt (SF monospaced digits, light) at (384, 416.5), inside a 160 pt badge. |
| R-06 | Badge drawn in front of the numerals. Portrait: the badge sits between the two rows and the rows keep their vertical positions, so no digit is covered. Landscape: the badge sits inside the 220 pt channel between the two advance boxes of each row; ink-to-badge clearance is 25.4–121.6 pt for every digit combination, so no digit is covered. |
| R-07 | Badge fill one step lighter than the card; 1 pt accent ring at 55% night / 45% day; plus a 6 pt fill-coloured outline and an outer glow (night `rgba(45,212,191,0.28)` radius 36, day `rgba(15,118,110,0.18)` radius 24) for a floating-disc feel. |
| R-07b | The badge glow breathes: 12 cycles per minute (5 s period), opacity oscillating 60%–100% of the palette value, as a cheap opacity animation on the glow layer. |
| R-08 | No caption, date, footer or other chrome. |
| R-09 | No halo on the clock card. |

### 5.3 Tiles and halos

| ID | Requirement |
|---|---|
| R-10 | Four 175 × 175 squares, 12 pt gaps, 16 pt margins, radius 22, 20 pt inner padding. |
| R-11 | Top line: 6 pt status dot + title left, unit right, 13 pt; unit darker than title; dot glows 8 pt in the halo colour. |
| R-12 | Value 64 pt tabular, horizontally and vertically centred. A tile whose source is offline shows `--` instead of a value; no stale or placeholder number is ever drawn. |
| R-12b | Bottom caption row (13 pt, unit colour, bottom 14 pt). Every one of the eight keys has a caption: 室外温度 `高 x° · 低 y°` (today's outdoor high/low); 室内温度 `高 x° · 低 y°` (today's indoor high/low); 室外湿度 the located city (e.g. `上海·浦东`); 室内湿度 `高 x% · 低 y%` (today's indoor high/low); 室外PM2.5 wind direction + Beaufort scale (e.g. `东北风 3级`); 室内PM2.5 `最高 x µg/m³` (today's indoor peak); 室外气压 `紫外线 <等级>` from the current `uv_index` (低/中等/高/很高/极高); 室内CO₂ `最高 x ppm` (today's indoor peak). A missing metric renders as `--`; a tile whose source is offline shows no caption at all. Tiles without a caption keep the value centred. |
| R-13 | Indoor sources: green halo. Outdoor sources: blue halo. A tile whose source is offline: red halo, which replaces the indoor/outdoor colour rather than layering on top of it. |
| R-14 | Halo = 1.5 pt ring at 55% night / 45% day plus a soft path-based glow: radius 22 pt, 38% opacity at night, 30% in day. |
| R-15 | Halo colors: indoor `#34D399`, outdoor `#60A5FA`, failure `#F87171` at night and `#DC2626` in day. |

Mockups and captures: `docs/mockups/redesign/redesign_a_futura_night.png`, `docs/mockups/redesign/redesign_a_futura_day.png` (source `Tools/mockup_a_ambient.html`).

## 6. Interaction

| ID | Requirement |
|---|---|
| R-16b | Single tap on a tile flips it (3D flip, 0.4 s) to its paired key. 温度/湿度/PM2.5 flip between indoor and outdoor; 室内CO₂ flips to 室外气压 and back — the two leftover keys are paired with each other, because there is no outdoor CO₂ and no indoor pressure, and this pairing is what keeps all eight keys reachable now that the picker is gone. A flip that would duplicate a source already on another tile is ignored. The flipped assignment persists. |
| R-19 | 1.5 s long press on the clock card opens settings. |
| R-20 | Outdoor data refreshes every 10 minutes together with a one-shot GPS fix, and immediately when the calendar day rolls over so the new day's sunrise/sunset arrives without waiting for the next poll. Indoor data would poll the Mac bridge every 30 s; that client does not exist yet. |

Sensor keys (8): 室内温度 室内湿度 室内PM2.5 室内CO₂ · 室外温度 室外湿度 室外PM2.5 室外气压. AQI and TVOC are gone entirely (no indoor AQI, no indoor TVOC, no indoor pressure, no outdoor AQI); `AirQualityIndex` was deleted with them.

Default tiles: 室外温度, 室外湿度, 室外PM2.5, 室外气压. The tile picker that used to reassign a tile to any of the eight keys is removed: a tile can now only be flipped to its counterpart (R-16b) or reset to the defaults from settings. The removed picker behaviour is recorded in 17.1 (todo 18) so it can be rebuilt inside the settings face.

## 7. Appearance

| ID | Requirement |
|---|---|
| R-21 | Day and night appearances. |
| R-22 | Auto follows the real sunrise and sunset of the located city, taken from the Open-Meteo `daily.sunrise` / `daily.sunset` fields of the last successful outdoor fetch and cached in `NSUserDefaults`. |
| R-23 | Falls back to 06:00/18:00 when no sunrise/sunset is known (no fix yet, the outdoor fetch failed with nothing cached, or the cached pair belongs to an earlier day). |
| R-24 | Crossfade allowed; no heavy animation. |

Night palette: page gradient `#04060B`→`#0B111D` (top→bottom), card `#0C1220`, tile `#111827`, card border `rgba(255,255,255,0.07)`, numerals `#F5F7FA`, title `#7E8FA6`, unit `#64748B`, accent `#2DD4BF`, failure `#F87171`, badge fill `#131C2C`, ring `rgba(45,212,191,0.55)`, badge glow `rgba(45,212,191,0.28)`. Clock card: inset 1 pt top highlight `rgba(255,255,255,0.05)` + depth shadow `0 18 48 rgba(0,0,0,0.28)`.

Day palette: page gradient `#F7F2E8`→`#ECE5D6`, card `#FCFAF4`, tile `#FFFFFF`, card border `rgba(20,24,31,0.09)`, numerals `#14181F`, title `#79838F`, unit `#4B5563`, accent `#0F766E`, failure `#DC2626`, badge fill `#FFFFFF`, ring `rgba(15,118,110,0.50)`, badge glow `rgba(15,118,110,0.18)`. Clock card: inset 1 pt top highlight `rgba(255,255,255,0.85)` + depth shadow `0 12 32 rgba(84,70,46,0.14)`.

## 8. Data architecture

### 8.1 Why not HomeKit

HomeKit requires the HomeKit entitlement. Free Personal Team provisioning — the basis of the current Sideloadly install flow — does not include it; a paid Apple Developer Program membership and a provisioning profile with HomeKit would be required, along with Apple Configurator installation (Xcode 16 cannot install on iOS 12). Additionally, no HomeKit devices or bridge exist yet. HomeKit is therefore out of scope for this release.

### 8.2 Indoor: Mac bridge (not implemented)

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
- `temp_high`/`temp_low`, `humidity_high`/`humidity_low`, `pm25_max` and `co2_max` are that location's daily extremes so far today; they feed the indoor captions in R-12b. `pressure`, `tvoc` and `aqi` are no longer part of the contract.
- Planned refresh: the app polls every 30 s. A failure never keeps the last successful values — the indoor tiles go straight to `--` on a red glow (R-12, R-13).

### 8.3 Outdoor: direct Open-Meteo

The iPad requests Open-Meteo itself over HTTPS; no Mac is involved. Verified on the device: both endpoints return JSON on iPadOS 12.5.8.

- Forecast: `https://api.open-meteo.com/v1/forecast?latitude=…&longitude=…&current=temperature_2m,relative_humidity_2m,surface_pressure,wind_direction_10m,wind_speed_10m,uv_index&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto`
- Air quality: `https://air-quality-api.open-meteo.com/v1/air-quality?latitude=…&longitude=…&current=pm2_5&timezone=auto`
- Mapping: `temperature_2m` → 室外温度, `relative_humidity_2m` → 室外湿度, `surface_pressure` → 室外气压, `pm2_5` → 室外PM2.5. There is no AQI key any more, so `pm2_5` is only shown as PM2.5; the China HJ 633 table was removed with it.
- `daily.temperature_2m_max` / `_min` (first element = today) feed the 室外温度 caption; `wind_direction_10m` (degrees) maps to the eight Chinese compass names; `wind_speed_10m` (km/h) is converted to a Beaufort level and both feed the 室外PM2.5 caption; `uv_index` maps to 低/中等/高/很高/极高 and feeds the 室外气压 caption.
- `daily.sunrise` / `daily.sunset` are local-time strings parsed with the response's `utc_offset_seconds`; they drive R-22.
- Upstream cadence: current conditions update every 15 minutes and air quality hourly, so the app polls every 10 minutes (R-20). The free tier allows 10,000 calls/day and 600/minute.
- Failure: a failed forecast request marks the whole outdoor source offline (`--` + red glow). A failed air-quality request leaves only 室外PM2.5 empty while the rest of the outdoor readings stay valid.

### 8.4 Location and city

- `CLLocationManager` with `desiredAccuracy = kCLLocationAccuracyHundredMeters` and a one-shot `requestLocation()` per refresh; the app never tracks continuously.
- Authorisation is `WhenInUse` and `NSLocationWhenInUseUsageDescription` is declared, so the first launch shows the system prompt and someone has to tap Allow once.
- `CLGeocoder` reverse-geocodes the fix into `城市·区县` (e.g. `上海·浦东`); it is rate limited, so the lookup only repeats when the fix has moved more than 1 km.
- The last good coordinate, city and sunrise/sunset pair are cached in `NSUserDefaults`, so a failed fix still allows a weather request and a correct appearance.
- A failed fix with nothing cached makes the outdoor source unreachable: outdoor tiles show `--` on a red glow and the appearance falls back to R-23.

### 8.5 Sunrise and sunset

Day/night uses the `daily.sunrise` / `daily.sunset` values of the last successful outdoor fetch (R-22), cached so a later failure does not change the appearance. No separate solar calculation is used.

### 8.6 Status and formatting

- Offline line: shown only when a source that is actually displayed on a tile is offline, e.g. `室外数据离线 · 上次更新 HH:mm` or `室内、室外数据离线`. The time is the last successful outdoor fetch and is omitted when there has never been one.
- Temperature 1 decimal; all other keys integers. Units: °C, %, µg/m³, ppm, hPa.
- No demo source exists any more; nothing on screen is simulated.

## 9. Kiosk behaviour

| ID | Requirement |
|---|---|
| R-25 | Idle timer disabled while foregrounded. |
| R-26 | Brightness Auto or Schedule. |
| R-27 | Auto: app never changes brightness. Schedule: app sets brightness by band. |
| R-28 | Bands: 01–06 8%, 06–09 50%, 09–16 100%, 16–01 75%; 8% floor; editable; restore previous brightness on background. |
| R-29 | Schedule determinism requires Auto-Brightness to be off in iPad Settings; the app cannot detect or toggle it. |
| R-30 | Location is a one-shot fix requested with each outdoor refresh; the app never tracks continuously and declares no background location mode. |

## 10. Settings

- Appearance: Auto / Day / Night; the Auto note explains sunrise/sunset with the 06:00/18:00 fallback.
- Brightness: Auto / Schedule; schedule reference (editor next iteration).
- Data: notes only — outdoor is Open-Meteo via GPS every 10 minutes, indoor is the Mac bridge and not connected yet, and the first launch asks for location permission. There is no data-source switch and no bridge URL/token field, because there is no bridge client to configure.
- Tiles: restore default tiles; the note explains the single-tap flip.
- About: version, “Weather data by Open-Meteo.com”, and that location is the device GPS used only for local weather and sunrise/sunset.

## 11. Non-functional

- Cold launch ≤ 2 s; memory ≤ 100 MB; 1 s clock without layout shift; no blurs/heavy shadows except the four halo shadows; offline resilience; correct at 1×/2×.
- No simulated data anywhere in the app; a failed location fix must not block launch or the clock.

## 12. Acceptance criteria

1. Clock card 736 × 801 at (16,16), radius 24; Futura Medium 420 pt numerals in fixed advance columns (259.2 pt slots, 30 pt gap in portrait, advance boxes on the 220 pt channel in landscape); seconds 100 pt in a 160 pt floating badge (ring + outer glow).
2. Four 175 pt tiles at y=833 with status-dot header, 64 pt centred values, and caption rows on every tile whose source is online (R-12b).
3. Indoor tiles show green halos (with dots), outdoor tiles blue, a tile whose source is offline a red halo with `--`; clock card has none.
4. Default tiles are 室外温度 / 室外湿度 / 室外PM2.5 / 室外气压; single tap flips a tile to its counterpart and persists.
5. Long press clock → settings.
6. Outdoor readings come from Open-Meteo for the GPS location and refresh every 10 minutes; the humidity caption shows the real located city.
7. With the network unavailable, outdoor tiles show `--` on a red glow and no stale value; the offline line names only the sources that are on screen.
8. Appearance follows the located city's sunrise and sunset, falling back to 06:00/18:00 when they are unknown.
9. Brightness Auto leaves brightness untouched; Schedule applies bands and restores on background.
10. Builds for arm64/iOS 12.0 and runs on iPadOS 12.5.8.
11. Landscape: clock card 801 × 736 at (16,16) with the tile column on the right; two-line 420 pt clock; nothing clipped at the screen edges.
12. No tile anywhere shows a simulated value: the demo source no longer exists.

## 13. Resolved decisions

| ID | Decision |
|---|---|
| D-01 | Palettes in section 7. |
| D-02 | No caption/date; no time halo. |
| D-03 | Settings via 1.5 s clock long press. |
| D-04 | Clock Futura Medium 420 pt in fixed advance columns; 160 pt floating badge (ring + glow). |
| D-05 | Tiles 175 pt, radius 22, padding 20, value 64 centred, unit top-right darker, caption row per R-12b. |
| D-06 | Tile halos: green indoor `#34D399`, blue outdoor `#60A5FA`; ring 1.5 + glow radius 22. |
| D-13 | Page backgrounds are vertical gradients (see section 7); clock card carries inner highlight + depth shadow. |
| D-14 | Status dots prefix tile titles (halo colour, 8 pt glow). |
| D-15 | Single-tap tile flip to the paired key: indoor/outdoor counterpart for 温度/湿度/PM2.5, and 室内CO₂ ↔ 室外气压 for the two leftover keys (a pairing for reachability, not the same quantity indoors and outdoors). No-op for duplicate-producing flips. |
| D-16 | Badge glow breathing at 12 cycles/min via opacity animation. |
| D-17 | All orientations supported; landscape rotates the composition (card 801 × 736, tiles in a right-hand column) and keeps the two-line 420 pt clock. |
| D-18 | Digit alignment: fixed advance columns in both orientations (R-03). Rejected: whole-row centring by advance width (it lets the channel drift up to 67.6 pt off the badge in landscape, and the 355 pt channel needed to absorb that does not fit the 801 pt card), and the previous landscape rule of pinning inner ink edges (it pushed the outer edges apart by up to 135 pt). Residual misalignment is glyph ink only. |
| D-07 | Integration: Mac HTTP bridge with generic JSON; no HomeKit entitlement. |
| D-08 | Default tiles: outdoor temperature/humidity/PM2.5/pressure. |
| D-10 | Offline line only, naming just the sources that are on screen. |
| D-11 | Brightness Auto/Schedule; 8/50/100/75%; 8% floor. |
| D-12 | Indoor source deferred until a Homebridge/米家 plugin is configured. |
| D-19 | Outdoor data is fetched by the iPad directly from Open-Meteo, located by its own GPS; the Mac bridge is indoor-only. |
| D-20 | A failed fetch never keeps the last successful values: the tile shows `--` on a red glow. |
| D-21 | City and sunrise/sunset come from the device GPS (reverse geocoding plus the Open-Meteo daily fields); ipwho.is is dropped. |
| D-22 | The demo source is deleted and the indoor bridge client is deferred, so indoor tiles stay in the failure state until the bridge exists. |
| D-23 | The tile picker is removed; tile assignment is flip-only plus restore-defaults. |

## 14. Open questions

| ID | Question | Proposal / default |
|---|---|---|
| OQ-01 | Bridge token: none, fixed bearer, or shared secret? | Fixed bearer token typed into settings. |
| OQ-02 | Default outdoor tiles: PM2.5 + pressure (AQI is gone). | Settled: PM2.5 + pressure; editable. |
| OQ-03 | Homebridge/米家 plugin and device mapping? | Decide after bridge MVP. |
| OQ-04 | Schedule editor UI (time pickers vs steppers)? | Four rows: start time + brightness stepper. |
| OQ-05 | Indoor bridge: does the app poll, or does the bridge push to the iPad? | Poll every 30 s first; pushing needs a listener on the iPad. |
| OQ-06 | Indoor tiles are permanently red until the bridge exists. Acceptable, or should indoor keys be hidden from the flip? | Accept for now; revisit when the bridge lands. |
| OQ-07 | Reverse geocoding is rate limited; is a 1 km move threshold enough? | 1 km; the city rarely changes. |

## 15. Recommendations

1. Keep the bridge schema minimal and optional-field tolerant; never let a missing sensor blank the whole screen.
2. Run the bridge as a LaunchAgent on the Mac so it survives reboots; document the LAN URL. The iPad has to be on the same Wi-Fi — a cellular connection cannot reach a LAN address.
3. Provide the stdlib Python bridge for indoor only; outdoor no longer needs it.
4. Do not poll Open-Meteo faster than its own cadence (15 min conditions, hourly air quality).
5. Restore screen brightness on background; never leave the panel dimmed after exit.

## 16. Milestones

1. PRD v0.6 approval; baseline IPA compiled.
2. Redesign implementation (see section 17); day/night captures on device.
3. Outdoor direct Open-Meteo + GPS location + sunrise/sunset appearance (this release).
4. Indoor bridge script + app bridge client/settings; Homebridge/米家 plugin mapping for indoor values.
5. Schedule editor; final device verification and signed IPA.

## 17. Work pipeline & backlog

| # | Task | Status |
|---|---|---|
| 1 | PRD v0.6 (redesign spec) | done |
| 2 | Baseline unsigned IPA (pre-redesign) | done |
| 3 | Theme.swift: gradient palettes, card border/highlight tokens, badge glow | done |
| 4 | DashboardViewController: gradient background layer, clock card shadow/highlight | done |
| 5 | ClockView: Futura Medium 420 pt, +30 tracking with centre compensation, floating badge glow | done |
| 6 | TileView: status dot, radius 22, softened halo, bottom caption row | done |
| 7 | EnvironmentData: temp_high/temp_low, wind, uv fields; UV level mapping | done (demo values removed in 0.10) |
| 8 | Day/night captures vs `docs/mockups/redesign/`; rebuild IPA | simulator smoke done; on-device day/night captures todo |
| 9 | Mac bridge (stdlib Python), indoor only | todo |
| 10 | App bridge client + settings (URL/token/test) for indoor | todo |
| 11 | Indoor source via Homebridge/米家 plugin | todo |
| 12 | Brightness schedule editor; final on-device verification | todo |
| 13 | Humidity tile city caption (bridge `city` field + demo value) | done |
| 14 | Tile single-tap flip to indoor/outdoor counterpart (R-16b) | done (flip and persistence observed in simulator) |
| 15 | Badge glow breathing animation, 12 cycles/min (R-07b) | done |
| 16 | All-orientation support + rotated landscape layout (R-01) | done (simulator captures: portrait, upside-down, landscape) |
| 17 | Tile data-failure state: red outer glow + `--` value, indoor and outdoor alike | done in 0.10 (type-checked; device run pending) |
| 18 | Clock card gestures: short tap toggles day/night; long press flips the card to an in-card settings face; long press again flips back | todo |
| 19 | Timer mode on the seconds badge: options replace the tile row, badge previews the duration, second tap starts | todo |
| 20 | 时间友好 (friendly time) rendering for 44 minutes / 44 seconds | todo |
| 21 | ClockView: fixed advance columns in both orientations (D-18, R-03/R-04/R-06) | done (simulator: predicted vs measured digit edges within 0.9 pt; no ink inside the badge) |
| 22 | Outdoor direct Open-Meteo client (OpenMeteoSource) + GPS location and reverse-geocoded city (LocationProvider) | done in 0.10 (type-checked; device run pending) |
| 23 | Sunrise/sunset appearance from the located city, cached with the 06:00/18:00 fallback | done in 0.10 (type-checked; device run pending) |
| 24 | Demo source deleted; indoor tiles stay in the failure state until the bridge client exists | done in 0.10 |
| 25 | Tile picker removed from code and PRD; behaviour recorded in 17.1 (todo 18) | done in 0.10 |
| 26 | Long press (1.2 s) on a tile refreshes every source immediately, with an update effect on that tile | todo |

### 17.1 Todo notes (17-20, 26)

**17 - Tile data-failure state (implemented in 0.10).** When a fetch fails for a tile's source, that tile's outer glow turns red and its value renders `--`; no stale value and no placeholder number is shown. Indoor and outdoor tiles behave identically. Resolved: the caption row is hidden entirely instead of half-filled; red replaces the indoor/outdoor halo colour rather than layering on it; the offline line stays but names only the sources that are on screen. This supersedes 8.2's "keep last successful values".

**18 - Clock card gestures.** Short tap on the clock card toggles day/night appearance. A 1.5 s long press flips the clock card in place to a settings face; a further long press flips back to the time face. The settings face is tentatively a radio group of external environment data sources plus a `时间友好` checkbox. Open points: how a manual tap interacts with the sun-driven automatic appearance (R-22/R-23) - override until the next sun change, or a temporary preview; whether this replaces the modal settings sheet (R-19, D-03) or only changes its entry point; whether the existing settings items (brightness, restore defaults, attribution) move onto the card face.

**Removed in 0.10 - tile picker, to be rebuilt on the settings face.** The picker was a full-screen modal opened by a 1.5 s long press on a tile: a 3 × 4 grid of the sensor keys (twelve at the time; eight since 0.10), the tile's current key highlighted, keys already used by another tile disabled, duplicates forbidden; tapping a key reassigned that tile, dismissed the sheet and persisted the assignment, and the tile showed pressed feedback during the hold. The settings face should host the same logic as a per-tile key selector with the same duplicate rule, instead of the long-press modal.

**19 - Timer mode.** Short tap on the seconds badge enters timer mode: the four environment tiles are replaced by `+10 秒`, `+1 分钟`, `+15 分钟` and a red cancel button, and the badge previews the selected duration. Tapping the badge again starts the countdown. Open points: whether option taps accumulate or select a single duration; what the badge shows while counting down and at zero, and how the tile row returns to the environment tiles; whether the badge breathing (R-07b) pauses in timer mode; whether the tile tap (R-16b) is suspended while the tiles show timer options; behaviour when the app is backgrounded mid-countdown.

**20 - 时间友好 (friendly time).** When the minute or the second value is 44, the raw pair is not shown: the first `4` stays, and the second `4` either renders as `3` with a small `+1` at its top-right corner, or is replaced by a random fruit emoji. Open points: which of the two renderings is the default (or whether the choice is random per occurrence); whether the rule covers only 44 or a wider set of values; size and position of the `+1` annotation and of the emoji against the 420 pt numeral and the 160 pt seconds badge; whether hours are affected; whether the layout rules in R-03/R-06 still hold once a non-numeral glyph is in the row.

**26 - Long-press refresh.** A 1.2 s long press on a tile refreshes **every** source immediately (outdoor Open-Meteo plus a fresh GPS fix, and the indoor bridge once it exists), not just that tile's source, and the pressed tile plays an update effect at the moment the new values land. Decided: the gesture is a long press rather than a double tap, so it does not delay or swallow the single-tap flip (R-16b); the refresh runs alongside the 0.4 s flip transition and neither cancels the other; a refresh that fails turns the tile red with `--` exactly like a scheduled refresh (R-12, R-13, D-20). Still open: what the update effect looks like (flash, pulse, spin) and how it reads on top of the failure glow; whether the tile shows pressed feedback during the hold; whether a second long press during an in-flight refresh is ignored or restarts it.
