"""Train the suspicious-LINK model.

    python -m ml.train_url --data data/urls.csv

CSV format: columns  url,label   (label: 1 = phishing/malicious, 0 = legitimate)
"""
import argparse
import json
import os

import joblib
import pandas as pd
import sklearn
from sklearn.ensemble import RandomForestClassifier
from sklearn.feature_extraction import DictVectorizer
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline

from app.ml_features import url_features


def build_pipeline() -> Pipeline:
    return Pipeline([
        ("vec", DictVectorizer(sparse=False)),
        (
            "clf",
            RandomForestClassifier(
                n_estimators=300,
                max_depth=24,
                min_samples_leaf=2,
                class_weight="balanced",
                random_state=42,
                n_jobs=-1,
            ),
        ),
    ])


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", nargs="+", required=True)
    ap.add_argument("--out", default="models/url_model.joblib")
    args = ap.parse_args()

    data = (
        pd.concat([pd.read_csv(p)[["url", "label"]] for p in args.data], ignore_index=True)
        .dropna()
        .drop_duplicates(subset="url")
    )
    data["label"] = data["label"].astype(int)
    print("class counts:\n", data["label"].value_counts().to_string())

    feats = [url_features(str(u)) for u in data["url"]]
    y = data["label"]
    X_tr, X_te, y_tr, y_te = train_test_split(
        feats, y, test_size=0.2, stratify=y, random_state=42
    )

    model = build_pipeline()
    model.fit(X_tr, y_tr)
    pred = model.predict(X_te)
    proba = model.predict_proba(X_te)[:, 1]
    roc_auc = float(roc_auc_score(y_te, proba)) if len(set(y_te)) > 1 else None
    cm = confusion_matrix(y_te, pred)

    print("\n=== TEST SET RESULTS (put these in your report) ===")
    print(classification_report(y_te, pred, target_names=["legit", "phishing"], digits=3))
    print(f"ROC-AUC: {roc_auc:.4f}" if roc_auc is not None else "ROC-AUC: N/A")
    print("confusion matrix [[TN FP] [FN TP]]:\n", cm)

    model.fit(feats, y)
    vec = model.named_steps["vec"]
    clf = model.named_steps["clf"]
    feature_importances = {
        name: round(float(imp), 4)
        for name, imp in sorted(
            zip(vec.get_feature_names_out(), clf.feature_importances_),
            key=lambda x: x[1],
            reverse=True,
        )
    }

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    joblib.dump(model, args.out)
    metrics = {
        "sklearn_version": sklearn.__version__,
        "total_rows": int(len(data)),
        "train_rows": int(len(X_tr)),
        "test_rows": int(len(X_te)),
        "roc_auc": round(roc_auc, 4) if roc_auc is not None else None,
        "confusion_matrix": cm.tolist(),
        "feature_importances": feature_importances,
        "classification_report": classification_report(y_te, pred, output_dict=True),
    }
    with open(args.out.replace(".joblib", "_metrics.json"), "w", encoding="utf-8") as f:
        json.dump(metrics, f, indent=2)
    print(f"\nsaved model -> {args.out}")


if __name__ == "__main__":
    main()
