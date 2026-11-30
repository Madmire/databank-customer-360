"""Génère les sessions digitales (app mobile et internet banking) pour enrichir le Customer 360.

Principe :
- chaque transaction digitale existante est précédée d'une session de connexion ;
- on ajoute des sessions de consultation (sans transaction) dont la fréquence dépend du client ;
- parmi les clients « dormants » (profil digital déclaré mais aucune transaction digitale sur 90 jours),
  la moitié continue à se connecter : ils consultent sans transiger.
Résultat écrit dans data/synthetic/digital_sessions.csv (graine fixe : le fichier est reproductible).
"""
from pathlib import Path

import numpy as np
import pandas as pd

AS_OF = pd.Timestamp("2025-12-31")
rng = np.random.default_rng(42)

xlsx = next(p for p in Path("data/raw").glob("*.xlsx") if not p.name.startswith("~$"))
customers = pd.read_excel(xlsx, sheet_name="Customers")
txns = pd.read_excel(xlsx, sheet_name="Transactions")

digital_txns = txns[txns["channel_id"].isin(["CH03", "CH04"])].copy()
recent_cutoff = AS_OF - pd.Timedelta(days=90)
digital_90d = set(digital_txns.loc[digital_txns["txn_datetime"].dt.normalize() > recent_cutoff, "customer_id"])
has_digital_txn = set(digital_txns["customer_id"])

# --- 1. une session de connexion avant chaque transaction digitale
before_txn = digital_txns[["customer_id", "txn_datetime", "channel_id"]].copy()
before_txn["session_datetime"] = before_txn["txn_datetime"] - pd.to_timedelta(
    rng.integers(1, 21, len(before_txn)), unit="m"
)
before_txn["duration_seconds"] = np.clip(rng.normal(180, 60, len(before_txn)), 40, 600).astype(int)
before_txn["screens_viewed"] = rng.integers(3, 10, len(before_txn))
before_txn["led_to_transaction"] = True
before_txn = before_txn.drop(columns="txn_datetime")

# --- 2. sessions de consultation, client par client
hours = np.arange(24)
hour_weights = np.array([1, 1, 1, 1, 1, 2, 4, 8, 8, 6, 5, 5, 7, 7, 5, 5, 5, 6, 8, 9, 9, 7, 4, 2], dtype=float)
hour_weights /= hour_weights.sum()

extra = []
for c in customers.itertuples():
    declared = c.mobile_app_active or c.internet_banking_active
    capable = declared or c.customer_id in has_digital_txn
    base_per_month = rng.lognormal(np.log(4), 0.6) if capable else 0.2

    # client déclaré actif sur le digital, mais sans transaction digitale récente
    dormant = declared and c.customer_id not in digital_90d
    goes_quiet = dormant and rng.random() < 0.5      # hypothèse : 1 dormant sur 2 ne se connecte plus du tout

    # app mobile ou internet banking ?
    mine = digital_txns[digital_txns["customer_id"] == c.customer_id]["channel_id"]
    if len(mine):
        channel = mine.mode().iloc[0]
    else:
        channel = "CH03" if c.mobile_app_active else "CH04"

    days = pd.date_range(pd.Timestamp(c.onboarding_date), AS_OF, freq="D")
    rate = np.full(len(days), base_per_month / 30)
    if goes_quiet:
        rate[days > recent_cutoff] = 0
    n_per_day = rng.poisson(rate)

    day_idx = np.repeat(np.arange(len(days)), n_per_day)
    n = len(day_idx)
    if n == 0:
        continue
    chosen_hours = rng.choice(hours, size=n, p=hour_weights)
    session_dt = (
        days[day_idx]
        + pd.to_timedelta(chosen_hours, unit="h")
        + pd.to_timedelta(rng.integers(0, 60, n), unit="m")
    )
    extra.append(pd.DataFrame({
        "customer_id": c.customer_id,
        "channel_id": channel,
        "session_datetime": session_dt,
        "duration_seconds": np.clip(rng.lognormal(np.log(90), 0.5, n), 15, 600).astype(int),
        "screens_viewed": rng.integers(1, 7, n),
        "led_to_transaction": False,
    }))

sessions = pd.concat([before_txn] + extra, ignore_index=True)
sessions = sessions[sessions["session_datetime"] < AS_OF + pd.Timedelta(days=1)]
sessions = sessions.sort_values(["session_datetime", "customer_id"]).reset_index(drop=True)
sessions.insert(0, "session_id", [f"S{i:06d}" for i in range(1, len(sessions) + 1)])

Path("data/synthetic").mkdir(parents=True, exist_ok=True)
sessions.to_csv("data/synthetic/digital_sessions.csv", index=False)

print(f"{len(sessions)} sessions, {sessions['customer_id'].nunique()} clients")
print(f"dont {sessions['led_to_transaction'].sum()} avec transaction")