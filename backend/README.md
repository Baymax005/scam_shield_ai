# ScamShield AI Backend

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/Baymax005/scam_shield_ai/blob/main/backend/ml/ScamShield_Colab_Training.ipynb)

Hybrid FastAPI detection service combining trained scikit-learn models (`text_model.joblib` + `url_model.joblib`), rule/URL heuristics, email authentication checks, Google Safe Browsing (optional), and Tesseract OCR.

## Local Setup

```powershell
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

## Endpoints

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/health` | Returns server status, loaded models (`text_model`, `url_model`), and `ocr` availability |
| `POST` | `/analyze` | Body: `{"type": "text" \| "link" \| "email", "content": "..."}` |
| `POST` | `/ocr` | Multipart upload (`file`), returns `{"text": "..."}` (images are processed in memory and never stored) |
| `POST` | `/feedback` | Body: `{"content": "...", "correct_label": "scam" \| "safe"}` |
| `GET` | `/models/metrics` | Returns loaded model status and saved evaluation metrics |
| `POST` | `/reload-models` | Reloads `.joblib` models from `backend/models/` without restarting |

## Testing

```powershell
.venv\Scripts\pytest.exe -v
```

See [data/README.md](data/README.md) for datasets and retraining instructions.
