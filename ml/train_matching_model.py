"""
FIXORA Final Year Project — Phase-I Module 4
AI/ML Provider Matching Model Training & Benchmark Evaluation Script

This script builds a synthetic benchmark dataset based on real-world on-demand
service marketplace parameters (distance, ratings, experience, trade capability,
certifications, and technician workload), trains a Scikit-Learn Random Forest
Regression model, evaluates generalization error (MAE, RMSE, R2), and serializes
the trained pipeline to `ml/models/matching_model.joblib`.
"""

import os
import json
import numpy as np
import pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestRegressor, GradientBoostingRegressor
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
import joblib

# Paths
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE_DIR, "data")
MODEL_DIR = os.path.join(BASE_DIR, "models")
os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(MODEL_DIR, exist_ok=True)

DATASET_PATH = os.path.join(DATA_DIR, "provider_matching_benchmark.csv")
MODEL_PATH = os.path.join(MODEL_DIR, "matching_model.joblib")
METRICS_PATH = os.path.join(BASE_DIR, "metrics.json")


def generate_benchmark_dataset(n_samples: int = 2500, random_seed: int = 42) -> pd.DataFrame:
    """
    Generates a realistic benchmark training dataset representing technician candidates
    evaluated across diversified on-demand dispatch conditions.
    """
    np.random.seed(random_seed)

    # 1. Geographic distance (km) between customer pickup and provider location: [0.2, 35.0]
    distance_km = np.random.exponential(scale=6.0, size=n_samples).clip(0.2, 35.0)

    # 2. Historical provider customer rating: skewed toward 4.0 - 5.0 [3.0, 5.0]
    rating = np.random.beta(a=8.0, b=1.5, size=n_samples) * 2.0 + 3.0
    rating = rating.clip(3.0, 5.0)

    # 3. Domain experience in years: [0.5, 20.0]
    experience_years = np.random.gamma(shape=2.5, scale=2.5, size=n_samples).clip(0.5, 20.0)

    # 4. Completed service jobs volume: [0, 450]
    completed_jobs = (experience_years * np.random.uniform(10, 35, size=n_samples)).astype(int).clip(0, 450)

    # 5. Skill qualification tier: 0.5 (Apprentice), 0.8 (Standard), 1.0 (Master)
    tier_choices = [0.5, 0.8, 1.0]
    tier_probs = [0.25, 0.50, 0.25]
    skill_tier_score = np.random.choice(tier_choices, size=n_samples, p=tier_probs)

    # 6. Trade license certification: binary [0, 1]
    is_certified = np.random.choice([0, 1], size=n_samples, p=[0.20, 0.80])

    # 7. Real-time active in-flight jobs (workload load): [0, 3]
    active_jobs = np.random.choice([0, 1, 2, 3], size=n_samples, p=[0.60, 0.25, 0.10, 0.05])

    # Ground truth formula for Match Compatibility Score S in [0, 100]
    # Positive weights: High rating, high skill, certification, reasonable experience
    # Penalties: High distance (latency penalty), heavy active workload
    proximity_score = (1.0 - (distance_km / 35.0)).clip(0.0, 1.0) * 35.0
    rating_score = ((rating - 3.0) / 2.0) * 25.0
    skill_score = skill_tier_score * 20.0
    experience_score = (np.minimum(experience_years, 10.0) / 10.0) * 10.0
    certification_score = is_certified * 5.0
    workload_penalty = active_jobs * 8.0

    noise = np.random.normal(loc=0.0, scale=1.5, size=n_samples)

    match_score = (
        proximity_score
        + rating_score
        + skill_score
        + experience_score
        + certification_score
        - workload_penalty
        + noise
    ).clip(15.0, 99.5)

    df = pd.DataFrame({
        "distance_km": np.round(distance_km, 2),
        "rating": np.round(rating, 2),
        "experience_years": np.round(experience_years, 1),
        "completed_jobs": completed_jobs,
        "skill_tier_score": skill_tier_score,
        "is_certified": is_certified,
        "active_jobs": active_jobs,
        "match_score": np.round(match_score, 2),
    })

    return df


def train_and_evaluate_model():
    """Trains Random Forest model pipeline, evaluates accuracy metrics, and saves artifact."""
    print("=== FIXORA AI/ML Provider Matching Model Training ===")

    # 1. Generate and save benchmark dataset
    df = generate_benchmark_dataset(n_samples=3000, random_seed=42)
    df.to_csv(DATASET_PATH, index=False)
    print(f"Generated benchmark dataset with {len(df)} rows at: {DATASET_PATH}")

    feature_cols = [
        "distance_km",
        "rating",
        "experience_years",
        "completed_jobs",
        "skill_tier_score",
        "is_certified",
        "active_jobs",
    ]
    target_col = "match_score"

    X = df[feature_cols]
    y = df[target_col]

    # 2. Train/Test split (80/20)
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.20, random_state=42
    )

    # 3. Construct regression pipeline with standard feature scaling
    pipeline = Pipeline([
        ("scaler", StandardScaler()),
        ("model", RandomForestRegressor(
            n_estimators=100,
            max_depth=7,
            min_samples_split=4,
            min_samples_leaf=2,
            random_state=42,
            n_jobs=-1,
        )),
    ])

    pipeline.fit(X_train, y_train)

    # 4. Evaluation
    y_pred_train = pipeline.predict(X_train)
    y_pred_test = pipeline.predict(X_test)

    train_mae = mean_absolute_error(y_train, y_pred_train)
    test_mae = mean_absolute_error(y_test, y_pred_test)
    test_rmse = np.sqrt(mean_squared_error(y_test, y_pred_test))
    test_r2 = r2_score(y_test, y_pred_test)

    print("\n--- Model Evaluation Results ---")
    print(f"Train MAE: {train_mae:.4f}")
    print(f"Test MAE:  {test_mae:.4f}")
    print(f"Test RMSE: {test_rmse:.4f}")
    print(f"Test R^2:  {test_r2:.4f}")

    # Feature Importance Analysis
    rf_model = pipeline.named_steps["model"]
    importances = rf_model.feature_importances_
    feat_imp = {col: round(float(imp), 4) for col, imp in zip(feature_cols, importances)}
    print(f"Feature Importances: {feat_imp}")

    # 5. Persist Model and Metrics
    metadata = {
        "model_name": "RandomForestRegressor",
        "model_version": "v1.0.0-academic",
        "features": feature_cols,
        "n_samples": len(df),
        "test_mae": round(float(test_mae), 4),
        "test_rmse": round(float(test_rmse), 4),
        "test_r2": round(float(test_r2), 4),
        "feature_importances": feat_imp,
    }

    joblib.dump(pipeline, MODEL_PATH)
    print(f"Saved trained model pipeline to: {MODEL_PATH}")

    with open(METRICS_PATH, "w", encoding="utf-8") as f:
        json.dump(metadata, f, indent=2)
    print(f"Saved evaluation metrics to: {METRICS_PATH}")

    return metadata


if __name__ == "__main__":
    train_and_evaluate_model()
