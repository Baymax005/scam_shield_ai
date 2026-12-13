# ScamShield AI Backend (Hybrid: Rules + Trained ML + OCR)

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/Baymax005/scam_shield_ai/blob/main/backend/ml/ScamShield_Colab_Training.ipynb)

```powershell
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

## Endpoints
- `GET  /health` → `{"status":"ok","models":{"text_model":bool,"url_model":bool},"ocr":bool}`
- `POST /analyze` → `{"type":"text"|"link"|"email","content":"..."}`
- `POST /ocr` → multipart image upload (`file`), returns `{"text":"..."}`
- `POST /feedback` → `{"content":"...","correct_label":"scam"|"safe"}`
- `GET  /models/metrics` → loaded model status + saved training metrics
- `POST /reload-models` → reload newly trained models without restarting

Without trained models in `backend/models/`, the API still works using rules, URL heuristics, and email header checks. With `text_model.joblib` and `url_model.joblib` in `backend/models/`, it uses the hybrid AI + rules engine. See [data/README.md](data/README.md) for dataset and training instructions.
