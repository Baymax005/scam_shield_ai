# Changelog

All notable changes to **ScamShield AI** are documented in this file.  
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [2.0.4] — 2026-12-14
**Author:** Muhammad Ali (`Baymax005`)

### Added
- **Safe QR Code Scam Scanner:** Integrated `mobile_scanner` (`QrScanScreen`) with a viewfinder, flashlight/camera switch, gallery QR scanning on mobile, and AI verification before opening any link (accessible from Dashboard and Check screen).
- **Report "Other" Custom Category & Moderation Flagging:** Added required *"What is this scam about?"* field when selecting **Other** on `ReportScamScreen`, added **Warn community (Report this scam)** on risky `ResultScreen` verdicts, and added **Flag wrong or misleading report** with Undo + Restore hidden reports in `AlertsScreen` / `AlertStore`.

### Changed
- **UI & Typography Overhaul:** Added `Plus Jakarta Sans` typography, unified electric-cobalt/emerald/amber/coral palette, framed web shell, cohesive Material `_rounded` icons across all screens, and redesigned `DashboardScreen` (layered Hero card, compact 4-tile Quick Actions row, unified Security Summary card with integrated proportion bar, removed duplicate Recent Scans).
- **Redesigned Alerts Screen:** Separated **Live Community Reports** (`LIVE` badge + pull-to-refresh) from **Common Scam Advisories** (`Scam Guide` badge, removed static report counts), and removed the redundant Headline field from `ReportScamScreen`.
- **Version Alignment:** Synchronized Flutter app (`pubspec.yaml`, Settings screen) and FastAPI (`main.py`) version to `2.0.4`.

### Fixed
- Reloaded `AlertStore` and `ScanStore` immediately after Firebase Sign In / Sign Up / Guest login (`AuthService`), and kept Firestore `scam_alerts` writes strictly aligned to `{category, details, createdAt}` rules (`Other: <customType>`).

---

## [2.0.3] — 2026-12-14
**Author:** Muhammad Zunair (`Zunair23`)  
**Commits:** `8ad48ed` (PR #1 merge), `7544317`

### Added
- **Firebase Core & FlutterFire Config:** Configured Firebase (`app/firebase.json` for Android and Web) and initialized `Firebase.initializeApp` in `app/lib/main.dart`, adding `firebase_core`, `firebase_auth`, and `cloud_firestore` dependencies.
- **Firebase Authentication:** Replaced local demo auth in `AuthService` with live `FirebaseAuth` (Email/Password sign-in & sign-up, Anonymous guest mode, sign-out, and auth state handling).
- **Cloud Firestore Sync:** Wired `ScanStore` to sync signed-in users' scan history with `users/{uid}/scans` and wired `AlertStore` to read/write live community scam reports in `scam_alerts`, preserving local offline caching fallback.
- **Firebase Test Mocks:** Updated `app/test/widget_test.dart` with Firebase platform interface mocks for testability.
- **Version Alignment:** Synchronized Flutter app (`pubspec.yaml`, Settings screen) and FastAPI (`main.py`) version to `2.0.3`.

---

## [2.0.2] — 2026-12-13
**Author:** Muhammad Ali (`Baymax005`)  
**Commits:** `62872d3`, `0d920d4`

### Added
- **Authentication & Guest Flow (Firebase-Ready):** Added `AuthScreen` (Sign In, Create Account, and Continue as Guest), `AuthService`, and an **Account** section in Settings with Sign In / Sign Out controls.
- **Live Community Scam Alerts:** Added `AlertStore` and wired `ReportScamScreen`, `AlertsScreen`, and `DashboardScreen` so submitted reports appear immediately in **Scam Alerts**.
- **Custom App Icon & Branding:** Generated a custom ScamShield AI shield-and-checkmark icon (`app/assets/icon/app_icon.png`) and updated launcher icons across Android, iOS, macOS, Web (`manifest.json`, `index.html`), and Windows (`app_icon.ico`).
- **Firebase Integration Guide:** Added `FIREBASE_SETUP.md` with free Spark-plan setup steps, Firestore Security Rules, `flutterfire configure` instructions, and `FIREBASE_HOOK` references.
- **Tests:** Added widget and unit tests for `AuthScreen` (Sign Up toggle + Continue as Guest) and `AlertStore.submitReport` (18/18 Flutter tests passing).

### Changed
- **Documentation Polish:** Replaced boilerplate `app/README.md`, updated root `README.md`, `backend/README.md`, and `backend/data/README.md` with accurate model metrics, API endpoints, and setup steps.
- **Version Alignment:** Synchronized Flutter app (`pubspec.yaml`, Settings screen) and FastAPI (`main.py`) version to `2.0.2`.

### Security & Hygiene
- Hardened root `.gitignore` to exclude Firebase/FlutterFire configs (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`), `.env*` secrets, signing keystores (`*.jks`, `*.keystore`, `key.properties`), and generated backend CSVs.
- Removed placeholder toy CSV datasets (`toy_text_DO_NOT_USE_FOR_REPORT.csv`, `toy_urls_DO_NOT_USE_FOR_REPORT.csv`) and stale demo/TODO comments.

---

## [2.0.1] — 2026-12-13
**Author:** Muhammad Ali (`Baymax005`)  
**Commit:** `8835f8a`

### Added
- **On-Device Offline OCR + Camera Scanner:** Integrated `google_mlkit_text_recognition` with a web-safe conditional import (`mlkit_ocr_io.dart` / `mlkit_ocr_stub.dart`) and added a Camera / Gallery picker sheet on the Check screen (also used by Android Share-Sheet image intake).
- **Share Result & AI Feedback Loop:** Wired `share_plus` on `ResultScreen` to share formatted risk summaries, added an AI Model Confidence badge (`ml_used` / `ml_confidence`), and added `"Yes, accurate / Report mistake"` feedback buttons connected to `POST /feedback`.
- **Learn Tab — Daily 5 Challenge:** Expanded quiz bank from 6 to 20 real-world scams and legitimate alerts, added a deterministic Daily 5 Challenge + random practice mode, and persisted streaks and accuracy in `SharedPreferences`.
- **Dashboard Breakdown Chart:** Added an animated Safe / Suspicious / High-Risk Scam donut chart (`ScanBreakdownChart`) on the Home Dashboard.
- **Configurable AI Server in Settings:** Added live `/health` + `/models/metrics` status indicator, F1-score badges, and editable Backend URL with 1-tap presets (`10.0.2.2`, `127.0.0.1`).

### Fixed
- **Onboarding Persistence:** Saved `has_seen_onboarding` so onboarding only displays on first launch.
- **Theme & Platform Config:** Fixed `RiskGauge` theme repainting, set Android app label to `ScamShield AI`, and added iOS camera/photo usage descriptions in `Info.plist`.

### Removed
- Removed the duplicate **Safety Guide** section from `HistoryScreen` and unused `ScanResult.demo` factory.

---

## [2.0.0] — 2026-12-13
**Author:** Muhammad Ali (`Baymax005`)  
**Commits:** `e431af4`, `7a06a32`, `61f0d80`

### Added
- **Real Trained AI/ML Models:** Trained and shipped `text_model.joblib` (Word + Char TF-IDF + Logistic Regression on 13,391 samples: **99.07% accuracy**, **98.71% F1**, **0.9986 ROC-AUC**) and `url_model.joblib` (22 structural features + Random Forest on 8,256 samples: **92.55% accuracy**, **92.76% F1**, **0.9781 ROC-AUC**), plus evaluation metrics JSONs and report charts in `backend/models/charts/`.
- **Google Colab Training Notebook:** Added `backend/ml/ScamShield_Colab_Training.ipynb` (with **Open in Colab** badge in README) to download public datasets, auto-fetch `local_pk.csv`, train both models, and export report artifacts.
- **Local Pakistani Dataset:** Added `backend/data/local_pk.csv` (180 unique scam and legitimate messages covering JazzCash, EasyPaisa, HBL, UBL, Meezan, BISP/Ehsaas, TCS/Pakistan Post, OTPs, and Roman Urdu).
- **Enhanced Detection & API:** Added Unicode homograph detection (`has_non_ascii`), fake government-lure detection (`has_gov_lure`), upfront-fee/private-number rules, `ml_used`/`ml_confidence` response fields, and `GET /models/metrics`.

### Fixed
- **False-Positive Reduction:** Replaced overly broad PIN/OTP rule with active credential-request matching and protective `"Do not share"` OTP exemption; removed blanket penalties on legitimate HTTPS websites outside the small trusted list (e.g. `gov.uk`).
- **Offline Parity & Tests:** Synced `LocalAnalyzer` with backend rules, URL heuristics, and email header checks; updated `local_analyzer_test.dart` and expanded `backend/tests/test_api.py` (15/15 passing).

---

## [1.0.0] — 2026-12-07
**Author:** Muhammad Zunair (`Zunair23`)  
**Commits:** `48f883e`, `a6bc07f`

### Added
- **Initial Flutter App Prototype:** 5-tab navigation shell (`Home`, `Check`, `Alerts`, `Learn`, `History`), Onboarding screens, `ResultScreen` with animated `RiskGauge`, `ReportScamScreen`, `SettingsScreen` with Light/Dark theme switcher, `ScanStore` (`SharedPreferences`), and Android `ACTION_SEND` share-sheet intake (`receive_sharing_intent`).
- **Initial FastAPI Backend Skeleton:** `/health`, `/analyze`, `/feedback`, `/reload-models`, and `/ocr` (Tesseract OCR) endpoints with rule-based text/URL/email checks and optional Google Safe Browsing integration.
- **ML Pipeline Skeleton:** Initial `ml_features.py`, `prepare_sms.py`, `train_text.py`, `train_url.py`, and starter test files.
