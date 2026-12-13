# Datasets & Model Training

## Recommended: Train on Google Colab

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/Baymax005/scam_shield_ai/blob/main/backend/ml/ScamShield_Colab_Training.ipynb)

1. Open [`backend/ml/ScamShield_Colab_Training.ipynb`](../ml/ScamShield_Colab_Training.ipynb) in Google Colab and run **Runtime → Run all**.
2. The notebook automatically downloads public datasets (UCI SMS Spam Collection, Hugging Face spam/phishing and URL corpora, OpenPhish, and Tranco top legitimate domains) and auto-fetches [`local_pk.csv`](local_pk.csv) (180 Pakistani bank, wallet, courier, OTP, and Roman Urdu samples).
3. Extract `text_model.joblib`, `url_model.joblib`, `text_model_metrics.json`, and `url_model_metrics.json` from `scamshield_models.zip` into `backend/models/`.
4. Restart the server (or call `POST /reload-models`) and verify `GET /health` reports `"text_model": true, "url_model": true`.

## Local CLI Training (Optional)

### 1. Text / Email Model (`text,label` where `1=scam`, `0=legit`)
- Convert UCI SMS Spam Collection: `python -m ml.prepare_sms path/to/SMSSpamCollection` → writes `data/text.csv`
- Train: `python -m ml.train_text --data data/text.csv data/local_pk.csv --extra data/feedback.csv`

### 2. URL Model (`url,label` where `1=phishing`, `0=legit`)
- Train: `python -m ml.train_url --data data/urls.csv`

Trained models and `*_metrics.json` are saved in `backend/models/` and served via `GET /models/metrics`.
