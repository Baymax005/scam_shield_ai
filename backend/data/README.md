# Datasets & Model Training

The two `toy_*_DO_NOT_USE_FOR_REPORT.csv` files are tiny invented samples only to
prove the scripts run. Never report results from them.

## Recommended: Train on Google Colab (with Real Public Datasets + `local_pk.csv`)

1. Upload `backend/ml/ScamShield_Colab_Training.ipynb` to [Google Colab](https://colab.research.google.com/).
2. Run all cells (`Runtime -> Run all`).
3. When prompted in Step 3, upload `backend/data/local_pk.csv` (180 Pakistani scam & legitimate messages) so the model learns local bank, wallet, courier, and Roman Urdu patterns.
4. Colab automatically downloads public datasets (UCI SMS Spam Collection, Hugging Face phishing/spam, OpenPhish, and Tranco top legitimate domains), trains both models with `scikit-learn==1.9.1`, prints Precision/Recall/F1/ROC-AUC, generates confusion-matrix plots, and downloads `scamshield_models.zip`.
5. Extract `text_model.joblib`, `url_model.joblib`, `text_model_metrics.json`, and `url_model_metrics.json` into `backend/models/`.
6. Start the backend (or `POST /reload-models`) and verify `GET /health` shows `"text_model": true, "url_model": true`.

## Local CLI Training (if you already have CSVs in `backend/data/`)

### 1. Text / email model (`text,label` where `1=scam`, `0=legit`)
- `python -m ml.prepare_sms path/to/SMSSpamCollection` -> writes `data/text.csv`
- `python -m ml.train_text --data data/text.csv data/local_pk.csv --extra data/feedback.csv`

### 2. Link model (`url,label` where `1=phishing`, `0=legit`)
- `python -m ml.train_url --data data/urls.csv`

Models and `*_metrics.json` are saved in `backend/models/` and served automatically by `GET /models/metrics`.
