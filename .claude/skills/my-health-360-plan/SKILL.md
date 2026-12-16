---
name: my-health-360-plan
description: Master feature plan, decisions and build order for the My Health 360 Flutter app (fitness and nutrition tracker, India first, Aura AI later). Use whenever implementing, extending or planning any feature of this app, or when the user says "next feature", "next phase" or asks what is planned.
---

# My Health 360: Plan and Decisions

## Project facts
- App name: **My Health 360**. Flutter and Dart. Project folder: `d:\Test\my_health_360`.
- Flutter SDK: `D:\Installed Softwares\flutter` (upgraded 2026-12-16 from 3.47.6 to Flutter 3.50.3 stable; Dart version moved with it). CI moved to 3.50.3 too (2026-12-16). Platforms: android, ios, web. Org: `com.myhealth360`.
- Market: **India first**. Android first, offline-first, small app size, works on low-end phones.
- AI coach name: **Aura AI**. AI features are **postponed**. Build the non-AI features first, one at a time as the user asks.
- Reference apps analysed: Healthify (Google Play id `com.healthifyme.basic`; also named "Healthify: AI Diet & Fitness" and "Healthify AI Weight Loss Coach"). Healthify's AI coach is Ria; ours is Aura AI.
- Work style: the user picks features one by one. Confirm which phase or feature to do before building. Do not build AI features unless asked.

## Logo (final: "Option 4", approved by the user)
- Concept: "M" monogram whose middle becomes a heartbeat line, inside a 360-degree ring with an arrowhead. Emerald to cyan to blue gradient on a dark navy rounded tile.
- Files in `assets/logo/`: `logo_icon.png` (rounded app icon), `logo_icon_square.png` (launcher icon source, no rounded corners), `logo_full.png` (horizontal, white background), `logo_full_dark.png` (horizontal, dark background).
- Brand colours: emerald (16,220,150), cyan (0,190,255), violet/blue (120,90,255); dark navy tile (10,13,28) to (30,38,66).
- Done: wired into pubspec (`assets/logo/`), launcher icon (flutter_launcher_icons from `logo_icon_square.png`) and native splash (flutter_native_splash) generated.
- Advertising set (SVG + 4096px PNG, text converted to outlines, Segoe UI Bold) in `assets/logo/advertising/`: `logo_icon`, `logo_icon_square`, `logo_mark` (symbol only, transparent), `logo_full_dark`, `logo_full_light` (.svg and .png). Not bundled in the app (subfolder is not in pubspec assets).

## Technical choices
- Feature-first folder structure. State: Riverpod. Local DB: SQLite via Drift. Charts: fl_chart. Notifications: flutter_local_notifications. Steps: pedometer plugin now, Health Connect later.
- Light and dark theme. Units switchable (kg/lb, cm/ft). English first, Hindi next.

## Phases and features
NOTE: the original phase lists below are the feature catalogue. Where they differ from the "Phase mapping (final)" and "Module structure" sections further down, the final mapping wins (e.g. compass, steps and workouts are Phase 2; GPS running/cycling/two-wheeler and camera heart rate are Phase 3; blood pressure and eye tests are Phase 4).

### Phase 1: Foundation
1. Branding: launcher icon, splash screen, theme and palette.
2. Onboarding: welcome slides, then profile setup (name, age, gender, height, weight, activity level, goal lose/maintain/gain, diet type veg/non-veg/egg/vegan).
3. Health calculations: BMI, BMR, TDEE, daily calorie/protein/carb/fat targets, water target.
4. Local storage: everything saved on device, works offline.
5. App shell: bottom navigation (Home, Diary, Track, Progress, Profile).

### Phase 2: Core tracking
6. Food diary: breakfast/lunch/snacks/dinner; built-in Indian food database (roti, dal, rice, idli, dosa...) with calories and macros; Indian portions (katori, roti count, glass, piece); search, recent, favourites, custom foods, copy yesterday; daily summary with calories remaining and macro bars.
7. Water tracker: quick-add buttons, daily goal, history.
8. Weight and body measurements: weight log, optional waist/chest/hip, trend chart, goal progress.
9. Activity and workouts: activity list (walking, running, cycling, yoga, gym, sports) with calories burned from duration; custom workouts; history.
10. Step counter: phone sensor, daily goal, distance and calories.
11. Sleep tracker: bedtime/wake time, sleep goal, quality rating, weekly view.

### Phase 3: Insight and engagement
12. Home dashboard: calorie ring, macros, water, steps, sleep at a glance, streak counter.
13. Progress and reports: weekly/monthly charts (calories, weight, water, steps, sleep), weekly summary.
14. Goals and achievements: badges, streaks, milestones.
15. Reminders: meals, water, workouts, sleep, weigh-in, custom times.
16. Settings: edit profile and goals, units, theme, language, notifications, data export (CSV/PDF) and backup.

### Phase 4: Health extras (the "360" differentiator)
17. Vitals log: blood pressure, blood sugar, heart rate, SpO2, charts and normal-range indicators.
18. Medication reminders: medicines, doses, times.
19. Health records: store reports and prescriptions with notes.
20. Family profiles: track a parent's or child's health in one account.
21. Health Connect sync: steps, sleep, heart rate from wearables.

### Phase 5: Later
22. Aura AI: chat coach, photo food recognition ("Aura Snap"), smart diet/workout plans, insights, voice. Must go through a backend proxy, never call the AI provider directly from the app. Use formulas and the food database for numbers (BMR, calories); use AI only for chat, photo recognition and plan generation. Safety guardrails: no diagnosis, no medication dosing, red-flag escalation, DPDP consent.
23. Cloud account and backup (login, sync). Backend suggestion: Firebase for the MVP.
24. Subscriptions and UPI payments (UPI AutoPay).
25. More Indian languages, barcode scanning for packaged foods.
26. Human coaching and doctor consults (needs medical/regulatory care).

### Added by the user (sensor, outdoor and screening features)
Analysed on 2026-12-01. Treat all as wellness/screening tools, not medical devices. Show disclaimers.
27. Heart rate: phone-camera PPG (finger on camera + flash). Feasible and approximate. Show BPM, history, resting-rate trend, "not a medical device" notice. Also read heart rate from wearables via Health Connect. Needs `camera` permission.
28. Blood pressure: a phone cannot measure it accurately. Do manual entry (systolic/diastolic/pulse), history, charts, AHA/WHO-style category colouring, and optional Bluetooth BP-cuff import later (BLE Blood Pressure profile or Health Connect). Do NOT ship camera-based BP estimation (unvalidated, misleading, regulatory risk).
29. Eye / visual test: screen-based screening only. Visual acuity (tumbling-E or Snellen-style, distance and screen-size calibration needed), colour-vision test (Ishihara-style plates), Amsler grid, contrast and astigmatism-style checks. Always say it does not replace an eye exam. Store results over time and suggest seeing an optometrist when scores drop.
30. Steps counter: Android step-counter sensor via pedometer plugin, Health Connect/Apple Health later; daily goal, distance, calories, history. Needs `ACTIVITY_RECOGNITION` permission.
31. Running tracker: GPS tracking with start/pause/stop, live distance, pace, duration, calories, split times, route map, history. Needs location permission and an Android foreground service so tracking continues when the screen is off. Map: OpenStreetMap tiles (free) or Google Maps.
32. Cycling tracker: same GPS engine as running with speed, avg/max speed, distance, elevation, calories (MET based).
33. Two-wheeler (motorbike/scooter) trip tracker: same GPS engine; speed, distance, trip duration, route, trip history, optional speed alert. Add a safety note (do not use the phone while riding). Calories not shown (not exercise).
34. Workouts: manual log and timers first (sets, reps, weight, rest timer, templates, history), built-in routines (home, gym, yoga, HIIT). Camera-based rep counting is a later idea.
35. Compass with 8 directions (N, NE, E, SE, S, SW, W, NW): magnetometer + accelerometer, heading in degrees, rotating dial, calibration hint (figure-8), accuracy indicator, tilt compensation. Optional later: Qibla/true north using location and declination.
Shared engine: build ONE activity-tracking service (GPS + timer + calories) reused by running, cycling and two-wheeler modes. Placement: running/cycling/two-wheeler/steps under an "Activity" tab; heart rate/BP/eye test under a "Vitals and Tests" area; compass under "Tools".
Suggested phase placement: steps, workouts, compass and heart-rate camera in Phase 2/3; running, cycling, two-wheeler (GPS engine) in Phase 3; BP log and eye tests in Phase 4 with the vitals log.

### Added from Healthify analysis (2026-12-02)
Gap features found in Healthify (com.healthifyme.basic) that the plan did not already have. Sources: App Store listing, Wikipedia, Healthify store pages, third-party reviews. The Play Store page and healthifyme.com feature pages could not be read (client-rendered / HTTP 403), so items marked (unverified) come from third-party text only. Already planned and NOT repeated: food diary, water, weight, sleep, steps, workouts, reminders, Aura AI coach and Aura Snap photo logging, barcode scan (Phase 5), human coaching (item 26), subscriptions (item 24), Health Connect (item 21).

Nutrition (module `nutrition`)
36. Quick text logging: type "2 roti and dal" and parse into diary entries with a rule-based parser (no AI). Phase 3.
37. Voice meal logging: speak the meal, convert speech to text, reuse the item 36 parser. Phase 3 or 5.
38. Meal health score: rule-based score per meal and per day from macros, fibre, sugar and portion. Phase 3. (Healthify's Snap also gives a health score.)
39. Fibre tracking: add fibre to every food, meal and daily target, not just protein/carb/fat. Phase 2 follow-up.
40. Much larger food database: Healthify claims 20,000+ Indian foods plus worldwide foods; ours is about 100. Grow in stages from ICMR-NIN IFCT 2017 and open data. Phase 3.
41. Recipes with ingredient lists and per-serving nutrition; add a recipe to the diary in one tap. Phase 3.
42. Grocery list generated from a meal plan or recipes. Phase 4.
43. Smart diet plan: personalised daily/weekly meal plan from calorie target, diet type and region. Template-based first (no AI), AI-generated later in Aura AI. Phase 4.
44. Food rating: mark a food or meal as healthy / okay / limit, with a reason. Rule-based first, AI later. Phase 3 (goes with item 38).
45. Auto Snap: log food photos found in the phone gallery without opening the app. Needs gallery permission, privacy consent and image recognition. Phase 5 with Aura Snap.
46. Meal journal: free-text note and mood per meal. Phase 3.
47. Hand-washing tracker (Healthify lists it, unverified): count and remind. Low priority, Phase 4.

Activity (module `activity`)
48. Large activity list: Healthify lists 1,000+ activities with MET values; ours is a short list. Expand the MET table. Phase 3.
49. Workout and yoga plans on request: no-equipment home workouts and yoga plans generated per goal and time available. Template plans first, AI later. Phase 4.

Insights (modules `dashboard_reports`, `aura_ai`)
50. Personalised insights and actionables: short "what to do next" cards from the diary, weight, water, sleep and steps. Rule-based in Phase 3, AI-written later.
51. Aura AI abilities modelled on Ria (Phase 5): meal plans, recipes, grocery list, "what should I eat now", rate a food, health education, insights on logs, workout and yoga plans, real-time voice conversation. Same safety rules as item 22.

Devices and integrations (modules `activity`, `vitals`, `body`)
52. Wearable and platform sync beyond Health Connect: Samsung Health, Google Fit, Fitbit, Garmin, Apple Health, Apple Watch (Healthify lists these). Android via Health Connect first, Apple Health when the iOS build ships. Phase 4.
53. Smart scale import: body fat, muscle mass, protein mass and bone mass (Healthify sells a scale). Bluetooth (BLE body composition profile) or Health Connect import, plus a body-composition section in `body`. Phase 4.
54. Continuous glucose monitor (CGM) import: Healthify sells a 14-day Abbott Libre sensor tied to its app (unverified details). Only a later idea; first do manual glucose log (vitals part 2) and show glucose against meals. Phase 5.
55. Voice assistant skill (Healthify has an Alexa skill, 2019): low priority, Phase 5.

Programs, community and partners (Phase 5, optional)
56. Condition programs: obesity, diabetes, cardiovascular prevention, built with medical partners (Healthify partners with Medanta, Apollo, Manipal). Needs doctors and regulatory care. Same rule as item 26.
57. Counselling / mental wellness (Healthify announced HealthifySense in 2020, availability unconfirmed): mood log and counselling access. Later, after a mood/stress check-in in `vitals`.
58. Challenges and community (unverified, third-party reports): daily/weekly challenges, shared progress, groups. Needs a backend (item 23). Phase 5.
59. Partner commerce (Healthify pilots, 2020, historical): healthy-restaurant ordering (Swiggy), gym/studio booking (Fitternity), grocery ordering (Milkbasket). Optional, Phase 5.
60. Pricing model for reference: Healthify is free with in-app purchases; Smart Plan and Healthify+ are paid, AI + human coach is the top tier. Use as input for item 24 (free core; paid plans, Aura AI and coaching).
Not found in Healthify (do not copy by assumption): intermittent-fasting tracker, reports section, meditation.

## Module structure (decided 2026-12-01)
Each module is a self-contained feature folder under `lib/features/<module>/` (own screens, state, data, models). Shared code only in `lib/core/` (theme, db, utils, widgets, permissions, units). Modules must not import each other's internals; they talk through `core` services or public interfaces.

| Module | Contains |
|---|---|
| `core` | theme, branding, Drift DB, units, permissions, health calculators (BMI/BMR/TDEE), shared widgets |
| `onboarding_profile` | splash, onboarding, profile, goals, settings |
| `nutrition` | food diary, Indian food DB, custom foods, water |
| `body` | weight, body measurements, progress charts |
| `activity` | steps, workouts, shared GPS tracking engine, running, cycling, two-wheeler |
| `sleep` | sleep log and weekly view |
| `vitals` | heart rate (camera), blood pressure log, glucose, SpO2, medications |
| `eye_tests` | visual acuity, colour vision, Amsler grid, contrast/astigmatism |
| `tools` | compass (8 directions), later Qibla/true north |
| `dashboard_reports` | home dashboard, reports, achievements, streaks |
| `reminders` | notifications for all modules |
| `records_family` | health records, family profiles |
| `aura_ai` | later: chat, snap, plans (via backend proxy) |

## Phase mapping (final)
(Updated 2026-12-02 with the Healthify items 36 to 60. Item numbers refer to the catalogue above.)
- **Phase 1 Foundation (DONE):** `core`, `onboarding_profile` (branding/launcher/splash, onboarding, profile, calculators, local DB, app shell).
- **Phase 2 Core tracking (CLOSED 2026-12-16):** `nutrition` (diary + Indian food DB + water), `body` (weight/measurements), `activity` part 1 (steps, manual workouts + timers), `sleep`, `tools` (compass 8 directions). Item 39 fibre tracking DONE 2026-12-02; compass verified by the user. Carried into Phase 3 (not blocking): confirm the develop APK build is green, test steps and the fibre/South Indian foods on a phone, and decide on custom workouts (user-defined activities).
- **Phase 3 Activity + insight (BUILT 2026-12-16, awaiting phone tests and green CI; Drift deliberately skipped):**
  - `activity` part 2: shared GPS engine (start/pause/stop, distance, pace, calories, splits, foreground service), running, cycling, two-wheeler, OpenStreetMap maps; item 48 large activity/MET list.
  - `vitals` part 1: heart rate via camera.
  - `dashboard_reports`: home dashboard, weekly/monthly charts, weekly summary, achievements/streaks; item 50 rule-based insight cards.
  - `reminders` (all modules), settings extras, CSV/PDF export and backup, Hindi language.
  - `nutrition` upgrades: items 36 text quick-log, 37 voice logging (Phase 3 or 5), 38 meal health score, 40 bigger food database, 41 recipes with ingredients, 44 healthy/okay/limit rating, 46 meal journal.
  - Likely move storage from shared_preferences to Drift here.
- **Phase 4 Health extras (360):**
  - `vitals` part 2: blood pressure log (manual/BLE), glucose, SpO2, medication reminders, range charts; item 47 hand-washing tracker.
  - `eye_tests`: letter chart + colour test first; Amsler/astigmatism later.
  - `records_family`, Health Connect sync; item 52 more wearable sync (Samsung Health, Google Fit, Fitbit, Garmin, Apple Health); item 53 smart-scale body composition import.
  - `nutrition`/`activity` plans: item 42 grocery list, item 43 template-based smart diet plan, item 49 workout and yoga plans.
- **Phase 5 Later:**
  - `aura_ai` (backend proxy only): chat, Aura Snap, smart plans, insights, voice; item 51 Ria-style abilities; item 45 Auto Snap.
  - Platform: cloud account/backup, subscriptions + UPI (informed by item 60), more languages, barcode scan.
  - Services: human coaching, doctor consults.
  - Healthify-inspired extras: 54 CGM import, 55 voice assistant skill, 56 condition programs, 57 counselling/mood, 58 challenges/community, 59 partner commerce.
- **Cross-cutting:** wellness disclaimers, DPDP consent, encrypted health data; real signing keystore before any Play Store release.
Decisions: maps = OpenStreetMap (free); eye test v1 = letter chart + colour test only; BP = manual/BLE only, no camera BP.

## India-specific notes
- Food data: base on ICMR-NIN IFCT 2017 composition tables and open derived datasets.
- Condition-aware modes later: diabetes, PCOS, thyroid, heart-healthy. Keep as wellness guidance, not medical advice.
- Privacy: follow the DPDP Act 2023 (explicit consent, deletion, parental consent for under-18s). Encrypt health data.

## Progress log
(Update this section as features are completed.)
- [x] Flutter project created (`flutter create`, default template).
- [x] Logo designed and approved (Option 4), 4 files in `assets/logo/`.
- [x] Plan extended with heart rate, BP, eye test, steps, running, cycling, two-wheeler, workouts, compass; module structure and final phase mapping saved (2026-12-01).
- [x] Phase 1 DONE (2026-12-01): launcher icon + native splash generated from logo, splash, 3-slide onboarding, profile form, BMI (Asia-Pacific)/BMR/TDEE/macro/water targets, app shell (Home, Diary, Track, Profile), theme (light/dark/system), reset-all-data.
- [x] Phase 2 DONE (2026-12-01): nutrition (food diary, ~100 Indian foods, custom foods, favourites, recents, copy-from-previous-day, water), body (weight + waist/chest/hip, trend chart, goal progress; weight log updates profile targets), activity part 1 (steps via pedometer, manual workouts with MET calories, stopwatch + rest timer), sleep (log, weekly chart, goal), tools (8-direction compass).
- [x] Healthify gap analysis added to the plan as items 36 to 60 (2026-12-02). Placement: items 36, 38, 40, 41, 44, 46, 48, 50 in Phase 3; 39 as a Phase 2 follow-up; 42, 43, 47, 49, 52, 53 in Phase 4; 37 in Phase 3 or 5; 45, 51, 54 to 59 in Phase 5.
- Storage note: data is stored as JSON in shared_preferences behind small notifiers (works on all platforms, no codegen). Move to SQLite/Drift when data volume or Phase 3 reports need it.
- Build check status: `flutter analyze` clean, `flutter test` 12/12 pass (as of 2026-12-02), `flutter build web --release` OK. Android/iOS builds NOT verified: this PC has no Android SDK (flutter doctor), no Chrome, and Visual Studio lacks the C++ workload. Sensors (steps, compass) are untested on a real device.
- [x] GitHub + CI (2026-12-01): repo https://github.com/BrittoZlink/my_health_360 (public). Branches `main` and `develop`. `.github/workflows/build-apk.yml` runs ONLY on push to `develop`: Java 17, Flutter 3.47.6 stable, `flutter pub get`, `analyze`, `test`, `flutter build apk --release`, then uploads the APK artifact `my-health-360-apk-<run number>` with `retention-days: 7` (auto-deleted after 7 days). On build failure a step prints Gradle errors as run annotations (readable via the public API without a login). Pushes to `main` do not build.
- Release APK is signed with Flutter's debug key (fine for testing, NOT for Play Store). Play Store needs a real keystore stored as GitHub secrets.
- Android fixes made for CI: `android/app/build.gradle.kts` `compileSdk = 37` (permission_handler_android requires SDK 37). Plugin `pedometer` applies Kotlin Gradle Plugin (warning only). Build result of the latest develop run (after the SDK 37 fix) was NOT confirmed: GitHub public API was rate-limited. Check https://github.com/BrittoZlink/my_health_360/actions.
- Git state (2026-12-16, latest): `develop` = 4dcabd6 (Phase 3 + battery tuning, pushed; triggers the CI APK build), `main` untouched = fcc3efa. Earlier: `develop` = 7507590, `main` = fcc3efa (merge of develop). Earlier, PR #1 develop->main was merged by the user on GitHub. Never force-push; main had a remote merge commit, so always `git fetch` first and merge, not overwrite.
- Auth notes (no secrets here): `gh` token in the keyring is invalid; pushes work through Git Credential Manager. API calls via `gh` need the user to run `gh auth login -h github.com` themselves. The auto-mode classifier blocked extracting the stored git credential for API use, so do not try that. Never ask for or store passwords/tokens in files, remotes or this skill. The user pasted an account password and a PAT in chat earlier; they were advised to rotate/revoke them.
- Workflow-file pitfall: do not write a literal carriage return or `'\r'` inside the workflow YAML via Python string replace (it broke the file and produced a run with no jobs).
- [x] Fibre tracking + compass smoothing (2026-12-02, committed 7507590, pushed to develop and main): fibre g per serving added to all 101 built-in foods (estimates), custom foods, diary entries (old entries back-filled from the built-in list), day totals, a Fibre bar on Home and Diary, and the add-food sheet. Fibre target = 14 g per 1000 kcal clamped to 25-40 g (`HealthCalc.fibreTargetG`). Compass: heading now smoothed on the short way round 0/360 (`smoothHeading`), one stream subscription per screen, and the calibration warning only fires on Android low accuracy (>35; Android reports 15/30/45). Tests 12/12, analyze clean. User already verified install + compass on a phone (steps check pending).
- [x] South Indian foods (2026-12-02, committed 7507590, pushed): 82 Kerala and Tamil Nadu items added to `indian_foods.dart` (food list now 183): 10 chutneys/sides (coconut, peanut, tomato, tomato thokku, onion, pudina, coriander, podi, pickle, papad), rasam, kootu, kuzhambus, avial, thoran, olan, stew, fish/prawn/chicken/mutton/beef curries and fries, Chicken 65/Chettinad, rice dishes, tiffin (appam, puttu, idiyappam, parotta, dosa and pongal variants), vadas, bajjis, Kerala snacks, fruits, filter coffee, payasam. New categories 'Chutneys & sides' and 'South Indian'. All values are estimates (kcal, macros, fibre) to be replaced with IFCT values in item 40. Items must stay grouped by category in the file (the add-food list groups consecutive rows).
- Micronutrient decision: do NOT add per-food micronutrients in Phase 2 (no verified IFCT numbers in the app yet; guessing would mislead). Revisit with item 40 (bigger food DB, Phase 3) and then track only India-relevant ones: iron, calcium, vitamin B12, vitamin D, sodium, added sugar.
- [x] Per-phase build list updated in "Phase mapping (final)" with items 36 to 60 (2026-12-02).
- [x] Phase 2 CLOSED (2026-12-16). Compass verified on a phone; steps, new foods and the CI build are carried into Phase 3 as checks.
- [x] Phase 3 BUILT (2026-12-16, committed 4dcabd6 and pushed to develop; not yet run on a phone). Status per task:
  - [~] 3.1 Drift: DELIBERATELY NOT DONE. Kept shared_preferences (JSON stores): the data volume is small, GPS routes are stored compressed under their own keys, and a blind migration with no Android SDK or device here risked corrupting user data. Revisit if the data grows or queries get slow.
  - [x] 3.2 Shared GPS engine: `lib/features/activity/gps/` (pure `gps_core.dart` + `tracking_state.dart`, geolocator foreground notification). 20 tests.
  - [x] 3.3 Running, cycling, two-wheeler (no calories), OpenStreetMap route, history/detail, 180+ activity MET catalogue, custom activities.
  - [x] 3.4 Camera heart rate (PPG): `lib/features/vitals/`, notice, history, resting trend.
  - [x] 3.5 Nutrition upgrades: quick log (typed + voice via speech_to_text), meal/day health score, healthy/okay/limit rating (heuristic: some dishes may need tuning), meal journal, recipes (12 samples + own), food DB now 380 items (197 new ones are estimates, not IFCT).
  - [x] 3.6 Progress tab: week/month/3-month charts (calories, weight, water, steps, sleep, tracked km, resting HR, exercise), summary, share text, streaks, 13 badges, rule-based insights, Home streak chip + top insight.
  - [x] 3.7 Reminders: `lib/features/reminders/` (meals, water, workout, bedtime, weigh-in, custom; inexact alarms; rescheduled at app start from HomeShell).
  - [x] 3.8 Settings: `lib/features/settings/` language (English/Hindi), units kg/lb and cm/ft-in, theme, goals, reminders, CSV (daily + food), PDF report (Latin text only), full JSON backup/restore, reset.
  - [x] Steps: background counting. `StepStore` turns the cumulative sensor into per-day steps (catches up steps walked while the app was closed; handles reboot); Android foreground service (type health) `step_service.dart` counts with the app closed, start-on-boot option, start/stop switch, battery-optimisation prompt; falls back to in-app counting. 5 tests.
  - [ ] 3.9 Carry-overs still open: green develop APK build (never run locally, Android SDK missing), real-phone tests of steps service, GPS, camera heart rate, reminders; Hindi covers navigation, Home, Track, Profile, Settings, Progress, Steps, onboarding and common buttons only (others stay English).
- Phase 3 new dependencies: flutter_foreground_task, geolocator, flutter_map, latlong2, camera, flutter_local_notifications, timezone, flutter_timezone, share_plus, path_provider, pdf, file_picker, speech_to_text, flutter_localizations. Android: manifest permissions + health FGS, core library desugaring in build.gradle.kts. iOS Info.plist usage strings added (iOS untested).
- Pitfall: `flutter pub add` with a quoted `{sdk: flutter}` argument fails on this PC (space in the Flutter path); edit pubspec.yaml directly.
- Open decisions: none blocking. Defaults chosen: OpenStreetMap, eye test v1 = letter chart + colour test, BP manual/BLE only.

- [x] Flutter SDK upgraded (2026-12-16): 3.47.6 -> 3.50.3 at `D:\Installed Softwares\flutter`. After the upgrade `flutter pub get` OK, `flutter test` 111/111 pass, `flutter analyze` 0 errors and 41 infos. 39 infos: `package:flutter/material.dart` is deprecated in favour of `package:material_ui/material_ui.dart`; 2 infos in `lib/app.dart` for `GlobalMaterialLocalizations` / `GlobalCupertinoLocalizations` (use material_ui / cupertino_ui). TODO (separate task): migrate imports in about 60 files, add `material_ui` to pubspec, and move CI to Flutter 3.50.3 at the same time (the new imports would break CI on 3.47.6). `dart fix --apply` fixes only 1 item.
- Pub cache `C:\Users\bt\AppData\Local\Pub\Cache` was cleared with `flutter pub cache clean --force` (it re-downloads; now about 466 MB). Nothing else outside the Flutter folder needed cleaning.
- [x] Battery tuning (2026-12-16, in 4dcabd6, untested on a phone): (the 5 m GPS filter and the 20 s notification limit below were REPLACED by the interval settings on 2026-12-17) GPS uses `LocationAccuracy.high` with a 5 m distance filter (full `best` only for two-wheeler mode); step foreground service repeat event 60 s -> 5 min; step notification updated at most every 20 s (in-app count stays live); workout timer redraws 1/s and stops when paused. Auto-pause is time-based (last move), so the distance filter does not affect it. Estimated drain: steps about 1-2%/day, GPS session about 5-10%/hour (estimate, not measured). Measure on a phone with Settings > Battery > App usage or `adb shell dumpsys batterystats`. Next idea if needed: one GPS fix every 3-5 s.
- Next steps: (1) check the green develop APK build on GitHub Actions; (2) phone tests (steps service incl. reboot and battery optimisation, GPS, heart rate, reminders, speech); (3) merge develop into main only after 1 and 2 pass; (4) material_ui migration plus CI Flutter bump; (5) further food-rating tuning; (6) start Phase 4.
- [x] material_ui migration (2026-12-16, local, not yet committed): all 39 files now import `package:material_ui/material_ui.dart` (no more `package:flutter/material.dart`); `material_ui` and `cupertino_ui` added as direct deps; `lib/app.dart` uses their `GlobalMaterialLocalizations` / `GlobalCupertinoLocalizations` and imports only `GlobalWidgetsLocalizations` from flutter_localizations (avoids ambiguous imports); CI workflow Flutter version is now 3.50.3. flutter_map 8.4 and fl_chart still use the old Material `Theme` internally, so `SimpleAttributionLayer` in `route_map.dart` is wrapped in `MaterialUiCompatibilityBridge` (deprecated, remove when flutter_map migrates). Result: `flutter analyze` No issues, 111/111 tests, web release build OK. Not tested on a device. If another plugin shows a "No Material widget" or missing MaterialLocalizations error, wrap that subtree in the same bridge.
- Steps daily reset (verified in `step_store.dart`, 2026-12-16): steps are stored per calendar day (`steps_history_v1`, key `yyyy-MM-dd`, about 400 days kept), so "today" restarts at 0 after midnight and older days stay for Progress charts and streaks. Each sensor reading adds (reading - last reading) to the day of that reading; a reading lower than the last means a reboot (delta = reading). Known small edge cases: the foreground notification refreshes every 5 min, so it can show yesterday's number for up to 5 min after midnight; steps walked across midnight with no reading in between are all counted on the new day; steps walked while counting is switched off are not added. Covered by 5 tests in `test/step_store_test.dart`; midnight and reboot behaviour still need a phone check.
- Photo food logging (decision pending, discussed 2026-12-16, nothing built): goal is photo of a dish -> AI names the items and ingredients -> match to our food DB -> user confirms portion. Findings: Pollinations.ai is not suitable as the main engine (needs an API key, no key may sit in an APK, photos go to third-party providers, no uptime guarantee, no commercial terms found). Options: (a) cloud Gemini through a tiny serverless proxy that holds the key (add per-device rate limit, daily cap, size limits; free tier may let Google use photos, so needs an opt-in notice); (b) user pastes own free Gemini key in Settings (no backend, good for a prototype); (c) on-device TFLite classifier trained on the Khana dataset (about 131k images, 80 Indian dishes; it is a dataset, not a model, so training is needed; names one dish only, no ingredients or thali; licence not yet checked); (d) Gemini Nano via ML Kit on supported phones only. Plan: prototype with (b), release with (a), consider (c) later for offline. Dedicated food APIs (FatSecret, Foodvisor, etc.) are paid. Free-tier numbers came from secondary sources: verify in AI Studio before building. Phase 4 item.
- [x] Reminders master switch (2026-12-16, local, not committed): `ReminderConfig.allPaused` (saved in JSON, default false) plus `active` (= not paused and anyEnabled). `buildSchedule` returns nothing when paused, so `RemindersNotifier.setAllPaused` cancels all alarms but keeps every setting; turning it back on reschedules. UI: top card on the Reminders screen ("Reminders" switch, amber card and a toast when paused, rest of the screen dimmed and untouchable); Settings > Reminders tile shows On / Off / Paused; permission banner only when `active`. The steps notification is separate (Android requires it while counting runs): use the "Count steps automatically" switch. Tests: 1 new in `test/reminders_logic_test.dart`, `test/reminders_screen_test.dart` (widget). Notification delivery itself still needs a phone check.
- [x] Launch splash logo trimmed (2026-12-16, local, not committed): cause = Android 12+ masks the native splash icon to a circle (about 2/3 of the image) and `logo_icon.png` fills its whole canvas, so the ring top/arrow and bottom were clipped. Fix: `assets/logo/splash_android12.png` (icon at 78% on a transparent 1152 canvas) used as `flutter_native_splash.android_12.image`, then `dart run flutter_native_splash:create` regenerated the `android12splash.png` files (other generated diffs are line endings only). Rule: any native splash icon must fit inside the middle 2/3 circle. Needs a phone check on Android 12+; pre-12 phones use the unchanged full image.
- [x] Progress "Day" tab (2026-12-16, local, not committed): 4th segment after Week / Month / 3 months (`_days == 0`). `lib/features/dashboard_reports/ui/day_view.dart` (`DayProgressView`, `dayStatProvider`): date row with previous/next day arrows (next disabled on today), tap the date to open `showDatePicker` (last 3 years up to today), "Back to today" link; the tab always opens on today. Shows that day's calories, protein, fibre vs goals, carbs/fat, water, steps, sleep, exercise minutes and kcal, tracked km, weight, meals by meal type (expandable) and workouts, or "Nothing was logged on this day". Streaks, summary and range charts are hidden on this tab. Default tab on opening Progress is still Week. Test: `test/day_view_test.dart`. Pitfall: do not run `dart format` on old files (project uses wide lines, it rewrote a whole file).
- [x] Screen gallery PDF (2026-12-16, local, not committed): `docs/My_Health_360_screens.pdf` (5 pages: cover plus 21 screens with sample data). Made by `tool/screenshots_test.dart` (flutter test, outside `test/` so it is not in the normal run): seeds a sample profile, 9 days of food, water, sleep, weight, workouts and steps, then renders each screen to PNG. Run: copy Roboto + MaterialIcons from `<flutter>/bin/cache/artifacts/material_fonts` to a folder without spaces, then `flutter test tool/screenshots_test.dart --dart-define=SHOT_DIR=<out> --dart-define=FONT_DIR=<fonts>` (paths with spaces break `--dart-define` through flutter.bat). Tricks needed under flutter test: load Roboto and MaterialIcons with FontLoader; give the theme text styles without a font family 'Roboto' (they draw as black boxes); set `debugDisableShadows = false` (shadows are solid black otherwise) and reset it in a tearDown; `FocusManager.highlightStrategy = alwaysTouch`. Not covered: map and live GPS screens, compass, heart-rate camera, onboarding slides 2 and 3. The PDF is stitched with Pillow.
- (OUTDATED, see CURRENT STATUS at the end) STATUS SNAPSHOT (2026-12-16, end of session): `develop` = 34f6fe7 on GitHub (Phase 3 + battery tuning + skill update). UNCOMMITTED in the working tree (66 files): material_ui migration and CI Flutter 3.50.3, reminders master switch, native splash fix (android12 padded icon), Progress Day tab, screens gallery tool and PDF in `docs/`, skill updates. Verified locally: `flutter analyze` clean, 114 tests pass, web release build OK (before the last few UI changes; re-run before pushing). Never verified on a device or by CI: Android compile of the Phase 3 plugins, steps service, GPS, camera, reminders, splash, Day tab, battery numbers.
- (OUTDATED, see CURRENT STATUS at the end) UPDATED NEXT STEPS: (1) commit and push the uncommitted work to `develop` only when the user says so, then read the CI result (needs `gh auth login` by the user, or the public Actions page); (2) phone tests: steps (midnight, reboot, battery optimisation), GPS, heart rate, reminders and master switch, splash on Android 12+, Day tab; (3) merge `develop` into `main` only after 1 and 2 pass; (4) photo food logging (stage 1: user-pasted Gemini key + image_picker + confirm screen matched to the food DB; stage 2: tiny proxy); (5) food-rating tuning, wider Hindi coverage, PDF Unicode font; (6) Phase 4 (eye test, BP, smart diet plan, micronutrients). This list replaces the earlier "Next steps" line.

## Ride and steps upgrade (requested and planned with the user 2026-12-17)
User decisions: automatic rides default to **Two-wheeler**; order = Stage 1, phone test, Stage 2, Stage 3.

### Stage 1: BUILT 2026-12-17 (pushed to develop; phone test pending)
- Progress tabs: `showSelectedIcon: false` and each label in a `FittedBox`, so "Week" stays on one line (also with large text and Hindi). Cause was the tick taking the width.
- Speed stuck after stopping. Cause: the 5 m `distanceFilter` meant Android sent no reading while standing still. Now `distanceFilter: 0`; `SessionAccumulator` shows 0 when the sensor speed is under 0.5 m/s, ignores drift within the GPS accuracy (x2 for vehicles) and keeps the anchor point so no distance is lost; `staleAfter(interval)` clears the speed and shows "Searching for GPS" when no usable reading arrives (6 s, longer for long intervals). Phones that report no speed send 0: handled by `_hasSpeedSensor`.
- New modes `TrackMode.car`, `bus`, `train` (ids `car`, `bus`, `train`). Use `mode.isVehicle` (no calories, speed alert), `mode.isDriving` (safety note: two-wheeler and car), `mode.maxAccuracyM` (60 m bus/train, 30 m others). Do not compare with `TrackMode.twoWheeler` for vehicle logic.
- Reports: `DayStat.trackedKm` = run + cycle only, new `DayStat.rideKm` = vehicles. Two charts on Progress, two cells on the Day tab, CSV column `ride_km` added at the end (`tracked_km` no longer includes rides).
- Interval settings, any whole number from 1 s to 1 hour (`lib/core/units/interval.dart`, shared `IntervalTile` in `lib/core/widgets/`): GPS default 2 s (`gpsIntervalProvider`, key `track_gps_interval_v1`, applies during a session, warning above 30 s), steps default 10 s (key `steps_interval_v1`). Tiles are in `activity/ui/tracking_settings_tiles.dart`, shown on the Steps / tracking screens and in Settings > Steps and GPS.
- Step saving: `StepFlusher` saves at most once per interval and always the newest counter value; a waiting reading keeps its own time, so steps before midnight stay on their day. The app sends `{'flush': true}` or `{'interval': n}` to the service isolate (`onReceiveData`) and waits up to 1 s for `flushed`; this runs on app resume, before counting is switched off and before the service restarts (avoids double counting).
- Hide the steps notification: Android requires a notification for the background service and only the user can hide it. `MainActivity.kt` channel `my_health_360/notifications` has `isVisible` and `openSettings` for the channel `step_counter`; `StepNotificationTile` opens that page and re-checks on return. Notification permission is now asked only once for steps (`steps_notif_asked_v1`).
- Tests: 141 pass (new: `tracking_state_test.dart`, `step_flusher_test.dart`, `stage1_ui_test.dart`, more in `gps_core_test.dart`).
- Phone checks: speed 0 at a signal; walking distance still right without the 5 m filter; steps keep counting with the notification hidden (documented by Android for app-wide denial only, NOT yet confirmed for one channel); the settings page opens on Samsung; 1 s intervals and battery use.

### Stage 2: NOT STARTED. Own Android ride service (fixes the stuck ride notification)
- Cause found by reading geolocator_android 5.3.0: the step service runs a second Flutter engine, so the plugin counts 2 engines. Swiping the app away during a ride leaves the GPS service and its notification running (`canStopLocationService` needs 0 engines), the ride is lost, and later Stops fail because `listenerCount` is then 2. Not reproduced on a phone. Until fixed: do not swipe the app away during a ride; Force stop clears a stuck one.
- Plan: Kotlin foreground service (type `location`) that reads GPS natively, writes readings to a file, shows mode, speed and distance with a Stop button, and removes its notification on Stop. Dart keeps the maths (`SessionAccumulator`) and imports finished rides. Use it for all modes. Do not put rides into the step service: its service type is fixed at start and the app restarts it on every launch.

### Stage 3: NOT STARTED. Automatic rides (needs Stage 2)
- "Auto-detect rides" switch, off by default; needs "Allow all the time" location (`ACCESS_BACKGROUND_LOCATION`, not in the manifest yet) and physical activity permission.
- Start: Activity Recognition Transition API IN_VEHICLE, then GPS (fixed 2 s interval) confirms above about 15 km/h. Stop: vehicle exit, or still for 5 minutes (adjustable), trailing wait trimmed. Very short trips ignored, "Auto" label, works after a reboot.
- Limits: Android does not tell the vehicle type (default Two-wheeler, changeable in history); the first 1-2 minutes may be missed; Play Store needs a background-location declaration.

## CURRENT STATUS (2026-12-17)
- `develop` holds everything up to Stage 1. The CI build of the previous commit adfb8d2 (run 11) was green, so the Phase 3 plugins do compile on Android. Check the run for the Stage 1 commit on the Actions page (first build with own Kotlin code). `main` is not updated.
- The user runs the app on a phone; the Progress screen and ride tracking were seen working there.
- "11 packages have newer versions incompatible with dependency constraints" is only information: other packages do not allow those versions yet. Do not force them.
- NEXT: (1) phone test of Stage 1; (2) Stage 2; (3) Stage 3; (4) merge `develop` into `main` after phone tests; (5) photo food logging, food-rating tuning, wider Hindi, PDF Unicode font; (6) Phase 4.
