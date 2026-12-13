# ScamShield AI

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/Baymax005/scam_shield_ai/blob/main/backend/ml/ScamShield_Colab_Training.ipynb)

AI-powered mobile app (Mobile App Development semester project) that checks whether SMS/WhatsApp messages, URLs, emails, and screenshots are scams or phishing attempts — with plain-language red-flag explanations and offline fallback.

---

## Project Architecture

| Folder / Doc | Stack | Purpose |
|---|---|---|
| [`app/`](app/) | Flutter / Dart | Mobile UI (Auth, Home, Check, Alerts, Learn, History), ML Kit offline OCR, Android Share-Sheet intake, and offline rule fallback (`LocalAnalyzer`) |
| [`backend/`](backend/) | FastAPI + scikit-learn + Tesseract OCR | Hybrid AI scoring (Word+Char TF-IDF Logistic Regression for text, 22-feature Random Forest for URLs, email header checks, OCR) |
| [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md) | Firebase Auth + Firestore | Step-by-step free Spark plan guide to connect the existing Login/Guest UI & live Alerts to Firebase |

---

## Train the AI Models (Google Colab)

Click the badge below (or open [`backend/ml/ScamShield_Colab_Training.ipynb`](backend/ml/ScamShield_Colab_Training.ipynb)) to train both models in the browser:

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/Baymax005/scam_shield_ai/blob/main/backend/ml/ScamShield_Colab_Training.ipynb)

1. Click **Runtime → Run all** in Google Colab.
2. Colab automatically downloads public SMS/phishing/URL datasets (UCI SMS Spam, Hugging Face, OpenPhish, Tranco) and auto-fetches [`backend/data/local_pk.csv`](backend/data/local_pk.csv).
3. Wait for `scamshield_models.zip` to download.
4. Extract `text_model.joblib`, `url_model.joblib`, `text_model_metrics.json`, and `url_model_metrics.json` into `backend/models/` and restart the backend (or call `POST /reload-models`).

---

## Run the Backend Locally

```powershell
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Key endpoints:
- `GET /health` — server status, loaded models, and OCR availability
- `POST /analyze` — `{"type": "text" | "link" | "email", "content": "..."}`
- `POST /ocr` — extract text from a screenshot image
- `POST /feedback` — store user corrections for retraining
- `GET /models/metrics` — view saved evaluation metrics (`roc_auc`, `confusion_matrix`, classification report)
- `POST /reload-models` — reload `.joblib` models without restarting

---

## Run the Flutter App

```powershell
cd app
flutter pub get

# Chrome / desktop (backend on localhost:8000)
flutter run

# Android emulator (host machine is 10.0.2.2)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Real phone on the same Wi-Fi
flutter run --dart-define=API_BASE_URL=http://<PC-IP>:8000
```

---

## Testing

```powershell
# Backend tests
cd backend
.venv\Scripts\pytest.exe -v

# Flutter tests
cd app
flutter test
```
