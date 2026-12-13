import csv
import json
import os
from datetime import datetime, timezone

from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware

from .schemas import AnalyzeRequest, AnalyzeResponse, FeedbackRequest
from .services import ml_model, ocr
from .services.analyzer import analyze

app = FastAPI(title="ScamShield AI API", version="2.0.3")

app.add_middleware(  # dev only: restrict origins before deploying publicly
    CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"]
)

FEEDBACK_FILE = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "data", "feedback.csv")
)


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "models": ml_model.status(), "ocr": ocr.available()}


@app.post("/analyze", response_model=AnalyzeResponse)
def analyze_endpoint(req: AnalyzeRequest) -> AnalyzeResponse:
    # Privacy: never log message content.
    return analyze(req.content, req.type)


@app.post("/feedback")
def feedback(req: FeedbackRequest) -> dict:
    """Stores a user's correction so the model can be retrained on it.
    Only call this when the user has agreed to share the message."""
    os.makedirs(os.path.dirname(FEEDBACK_FILE), exist_ok=True)
    new_file = not os.path.exists(FEEDBACK_FILE)
    with open(FEEDBACK_FILE, "a", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        if new_file:
            w.writerow(["text", "label", "date"])
        w.writerow([req.content, 1 if req.correct_label == "scam" else 0,
                    datetime.now(timezone.utc).isoformat()])
    return {"saved": True}


@app.post("/reload-models")
def reload_models() -> dict:
    """Call after retraining so the running server picks up new models."""
    ml_model.reload_models()
    return ml_model.status()


@app.get("/models/metrics")
def model_metrics() -> dict:
    """Returns loaded model status plus saved evaluation metrics if available."""
    metrics = {}
    for key, filename in (
        ("text_model", "text_model_metrics.json"),
        ("url_model", "url_model_metrics.json"),
    ):
        path = os.path.join(ml_model.MODEL_DIR, filename)
        if os.path.exists(path):
            try:
                with open(path, "r", encoding="utf-8") as f:
                    metrics[key] = json.load(f)
            except Exception:
                metrics[key] = {}
        else:
            metrics[key] = {}
    return {"models": ml_model.status(), "metrics": metrics}


MAX_IMAGE_BYTES = 6 * 1024 * 1024


@app.post("/ocr")
def ocr_endpoint(file: UploadFile = File(...)) -> dict:
    """Reads the text out of a screenshot. The image is not stored."""
    data = file.file.read(MAX_IMAGE_BYTES + 1)
    if len(data) > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="Image is too large (maximum 6 MB).")
    try:
        text = ocr.extract_text(data)
    except ocr.OcrBadImage as e:
        raise HTTPException(status_code=400, detail=str(e))
    except ocr.OcrUnavailable as e:
        raise HTTPException(status_code=503, detail=str(e))
    return {"text": text}
