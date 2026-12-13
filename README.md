# ScamShield AI

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/Baymax005/scam_shield_ai/blob/main/backend/ml/ScamShield_Colab_Training.ipynb)

AI-powered mobile application (Mobile App Development semester project) that detects scam SMS/WhatsApp messages, phishing URLs, fraudulent emails, and suspicious screenshots — providing a 0–100 risk score, red-flag breakdown, plain-language explanation, and offline on-device fallback.

---

## Key Features

- **Hybrid AI + Rules Engine**: Combines trained scikit-learn text and URL models with domain/homograph heuristics and email header authentication checks (`From` vs `Reply-To`, `SPF`/`DKIM`/`DMARC`).
- **Offline On-Device Fallback**: Runs local rule and URL analysis (`LocalAnalyzer`) whenever the backend server is unreachable.
- **Offline Screenshot & Camera OCR**: Uses Google ML Kit on Android/iOS to read text from photos and screenshots without internet, with server-side Tesseract OCR fallback on web/desktop.
- **Safe QR Code Scanner**: Scans QR codes via `mobile_scanner` and analyzes decoded URLs/text with AI before opening anything.
- **Android Share-Sheet Intake**: Long-press any WhatsApp/SMS message or screenshot and share directly into ScamShield AI for instant analysis.
- **Daily 5 Scam Quiz & Learn Tab**: 20 real-world scam/legit scenarios with a Daily 5 Challenge, random practice mode, and persistent streak tracking.
- **Firebase Auth & Cloud Firestore**: Live Email/Password login, Create Account, and Anonymous Guest mode with Firestore sync for user scan history (`users/{uid}/scans`) and community scam reports (`scam_alerts`).
- **Live Community Alerts & Reporting**: Separated **Community Reports** (`LIVE`) and **Common Scam Advisories**, custom `"Other"` scam-type input, report flagging with Undo/Restore, shareable scan warnings, and AI accuracy feedback (`/feedback`).
- **Modern Dashboard & Dark Mode**: Branded layered Hero card, compact 4-tile Quick Actions, unified Security Summary card with proportion bar, configurable Backend URL + live server health/F1 view in Settings, and System/Light/Dark theme support.

---

## Model Performance

Trained via [`backend/ml/ScamShield_Colab_Training.ipynb`](backend/ml/ScamShield_Colab_Training.ipynb) (`scikit-learn 1.9.1`) on public spam/phishing/URL corpora combined with [`backend/data/local_pk.csv`](backend/data/local_pk.csv):

| Model | Dataset Size | Accuracy | Precision (Scam/Phishing) | Recall (Scam/Phishing) | F1-Score | ROC-AUC |
|---|---:|---:|---:|---:|---:|---:|
| **Text Classifier** (Word + Char TF-IDF + Logistic Regression) | 13,391 samples | 99.07% | 99.17% | 98.25% | 98.71% | 0.9986 |
| **URL Classifier** (22 Structural Features + Random Forest) | 8,256 samples | 92.55% | 90.26% | 95.40% | 92.76% | 0.9781 |

Evaluation charts are stored in [`backend/models/charts/`](backend/models/charts/):
- [`text_confusion_matrix.png`](backend/models/charts/text_confusion_matrix.png)
- [`url_confusion_matrix.png`](backend/models/charts/url_confusion_matrix.png)
- [`url_feature_importance.png`](backend/models/charts/url_feature_importance.png)

---

## Repository Structure

| Path | Stack | Description |
|---|---|---|
| [`app/`](app/) | Flutter / Dart | Mobile & web client (Auth, Dashboard, Check, Alerts, Learn, History, Settings) |
| [`backend/`](backend/) | FastAPI + scikit-learn + Tesseract | Hybrid AI scoring service, trained `.joblib` models, OCR, and feedback loop |
| [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md) | Firebase Auth + Firestore | Step-by-step guide to connect the existing Auth & Alerts stores to Firebase |
| [`CHANGELOG.md`](CHANGELOG.md) | Release History | Versioned changelog from `v1.0.0` (initial prototype) through `v2.0.4` |

---

## Quick Start

### 1. Backend API
```powershell
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Pre-trained models are included in `backend/models/` (`text_model.joblib` and `url_model.joblib`) and load automatically on startup.

### 2. Flutter Mobile / Web App
```powershell
cd app
flutter pub get
flutter run
```

To connect a phone or emulator to your local backend, update **Backend URL** inside **Settings → AI server** (or pass `--dart-define`):
- **Android Emulator**: `http://10.0.2.2:8000`
- **Physical Phone (same Wi-Fi)**: `http://<PC-IP>:8000`
- **Chrome / Desktop**: `http://127.0.0.1:8000`

### 3. Retrain Models on Google Colab
1. Click the **Open in Colab** badge at the top of this README.
2. Run **Runtime → Run all** (the notebook auto-fetches `backend/data/local_pk.csv` alongside public datasets).
3. Extract `text_model.joblib`, `url_model.joblib`, `text_model_metrics.json`, and `url_model_metrics.json` from `scamshield_models.zip` into `backend/models/`, then restart the server or call `POST /reload-models`.

### 4. Firebase Integration
See [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md) for Firebase Spark (free) project creation, Firestore security rules, `flutterfire configure`, and exact `FIREBASE_HOOK` wiring steps.

---

## API Reference

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/health` | Server health, loaded ML models status, and OCR availability |
| `POST` | `/analyze` | Analyze `"text"`, `"link"`, or `"email"` content and return score, verdict, flags, explanation, tip, and `ml_used` / `ml_confidence` |
| `POST` | `/ocr` | Extract text from an uploaded screenshot image (`multipart/form-data`) |
| `POST` | `/feedback` | Save user accuracy feedback (`"scam"` or `"safe"`) to `backend/data/feedback.csv` |
| `GET` | `/models/metrics` | Return loaded model status and saved test-set evaluation metrics |
| `POST` | `/reload-models` | Reload `.joblib` models from `backend/models/` without restarting |

---

## Testing

```powershell
# Backend tests (15 tests)
cd backend
.venv\Scripts\pytest.exe -v

# Flutter static analysis & unit/widget tests (20 tests)
cd app
flutter analyze
flutter test
```
