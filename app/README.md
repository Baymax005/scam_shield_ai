# ScamShield AI — Flutter Client

Cross-platform Flutter client for **ScamShield AI** (Android, iOS, Web, and Desktop).

## Project Layout (`lib/`)

| Directory | Responsibility |
|---|---|
| `core/theme/` | Material 3 light/dark theme tokens (`app_colors.dart`, `ui.dart`, `theme_controller.dart`) |
| `core/constants/` & `core/utils/` | Safety tips and date/time formatting helpers |
| `models/` | `ScanResult` data model and verdict thresholds (`0–33` Safe, `34–66` Suspicious, `67–100` High-Risk Scam) |
| `services/` | `AnalysisService`, `ApiService`, `LocalAnalyzer` (offline fallback), `OcrService` (ML Kit + server fallback), `ShareIntake`, `ScanStore`, `AuthService`, and `AlertStore` |
| `features/` | `onboarding`, `auth`, `shell`, `dashboard`, `home` (Check), `qr` (QR scanner), `result`, `alerts`, `report`, `learn` (Daily 5), `history`, and `settings` |
| `widgets/` | Animated `RiskGauge` and `ScanBreakdownChart` |

## Running Locally

```powershell
cd app
flutter pub get

# Chrome / Desktop
flutter run

# Android Emulator (with backend on host port 8000)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Physical Android device on the same Wi-Fi
flutter run --dart-define=API_BASE_URL=http://<PC-IP>:8000
```

You can also change and test the backend URL at runtime under **Settings → AI server**.

## Testing & Verification

```powershell
flutter analyze
flutter test
```
