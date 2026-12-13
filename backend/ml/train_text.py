"""Train the scam/phishing TEXT model.

    python -m ml.train_text --data data/text.csv data/local_pk.csv --extra data/feedback.csv

CSV format: columns  text,label   (label: 1 = scam/phishing, 0 = legitimate)
"""
import argparse
import json
import os

import joblib
import pandas as pd
import sklearn
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import FeatureUnion, Pipeline

from app.ml_features import normalize


def build_pipeline(min_df: int = 2) -> Pipeline:
    features = FeatureUnion([
        (
            "word",
            TfidfVectorizer(
                ngram_range=(1, 2),
                min_df=min_df,
                sublinear_tf=True,
                strip_accents="unicode",
                max_features=40000,
            ),
        ),
        (
            "char",
            TfidfVectorizer(
                analyzer="char_wb",
                ngram_range=(3, 5),
                min_df=min_df,
                sublinear_tf=True,
                max_features=40000,
            ),
        ),
    ])
    return Pipeline([
        ("features", features),
        ("clf", LogisticRegression(max_iter=2000, C=2.0, class_weight="balanced")),
    ])


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", nargs="+", required=True)
    ap.add_argument("--extra", nargs="*", default=[], help="e.g. data/feedback.csv")
    ap.add_argument("--out", default="models/text_model.joblib")
    ap.add_argument("--min-df", type=int, default=2)
    args = ap.parse_args()

    frames = []
    for path in args.data + args.extra:
        if os.path.exists(path):
            df = pd.read_csv(path)
            frames.append(df[["text", "label"]])
            print(f"loaded {len(df):6d} rows from {path}")
        else:
            print(f"skip (not found): {path}")
    if not frames:
        raise SystemExit("No input datasets found.")

    data = pd.concat(frames, ignore_index=True).dropna()
    data["label"] = data["label"].astype(int)
    data = data.drop_duplicates(subset="text")
    print("\nclass counts:\n", data["label"].value_counts().to_string())

    X = data["text"].astype(str).map(normalize)
    y = data["label"]
    X_tr, X_te, y_tr, y_te = train_test_split(
        X, y, test_size=0.2, stratify=y, random_state=42
    )

    model = build_pipeline(min_df=args.min_df)
    model.fit(X_tr, y_tr)

    pred = model.predict(X_te)
    proba = model.predict_proba(X_te)[:, 1]
    roc_auc = float(roc_auc_score(y_te, proba)) if len(set(y_te)) > 1 else None
    cm = confusion_matrix(y_te, pred)

    print("\n=== TEST SET RESULTS (put these in your report) ===")
    print(classification_report(y_te, pred, target_names=["legit", "scam"], digits=3))
    print(f"ROC-AUC: {roc_auc:.4f}" if roc_auc is not None else "ROC-AUC: N/A")
    print("confusion matrix [[TN FP] [FN TP]]:\n", cm)

    # Retrain on everything for the shipped model
    model.fit(X, y)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    joblib.dump(model, args.out)

    metrics = {
        "sklearn_version": sklearn.__version__,
        "total_rows": int(len(data)),
        "train_rows": int(len(X_tr)),
        "test_rows": int(len(X_te)),
        "roc_auc": round(roc_auc, 4) if roc_auc is not None else None,
        "confusion_matrix": cm.tolist(),
        "classification_report": classification_report(y_te, pred, output_dict=True),
    }
    with open(args.out.replace(".joblib", "_metrics.json"), "w", encoding="utf-8") as f:
        json.dump(metrics, f, indent=2)
    print(f"\nsaved model -> {args.out}")


if __name__ == "__main__":
    main()
