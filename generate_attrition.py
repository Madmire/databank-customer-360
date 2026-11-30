"""Génère les départs observés APRÈS la date de référence (1er janvier au 31 mars 2026).

Objectif : pouvoir évaluer les flags du mart (précision, rappel, lift) contre un résultat observé ensuite.
Le résultat est SIMULÉ : le risque de départ de chaque client combine des signaux proches de ceux du mart
(baisse d'activité, plainte ouverte, interactions négatives...), d'autres que le mart n'utilise pas
(âge, nombre de produits, compte dormant) et une part d'aléa. Cela illustre la méthode d'évaluation ;
cela ne prouve pas que les règles fonctionnent sur la vraie banque.
Résultat écrit dans data/synthetic/customer_attrition.csv (graine fixe : reproductible).
"""
from pathlib import Path

import numpy as np
import pandas as pd

AS_OF = pd.Timestamp("2025-12-31")
OUTCOME_START, OUTCOME_END = pd.Timestamp("2026-01-02"), pd.Timestamp("2026-03-31")
TARGET_COUNT = 13           # 13 clients sur 140 (environ 9 %) partent sur la période
rng = np.random.default_rng(7)

xlsx = next(p for p in Path("data/raw").glob("*.xlsx") if not p.name.startswith("~$"))
sheet = lambda name: pd.read_excel(xlsx, sheet_name=name)
customers, accounts, txns = sheet("Customers"), sheet("Accounts"), sheet("Transactions")
cards, loans = sheet("Cards"), sheet("Loans")
interactions, complaints = sheet("Interactions"), sheet("Complaints")

ids = customers["customer_id"]
count = lambda df: df.groupby("customer_id").size().reindex(ids).fillna(0).to_numpy()

# --- signaux observables à la date de référence
txns["day"] = txns["txn_datetime"].dt.normalize()
txns = txns[txns["day"] <= AS_OF]
recent = txns[txns["day"] > AS_OF - pd.Timedelta(days=90)]
previous = txns[(txns["day"] > AS_OF - pd.Timedelta(days=180)) & (txns["day"] <= AS_OF - pd.Timedelta(days=90))]
txn_90, txn_prev = count(recent), count(previous)
drop_intensity = np.where(txn_prev >= 3, np.clip(1 - txn_90 / np.maximum(txn_prev, 1), 0, 1), 0)

days_since = (AS_OF - txns.groupby("customer_id")["day"].max().reindex(ids)).dt.days.fillna(365).to_numpy()
open_complaint = count(complaints[complaints["closed_date"].isna() | (complaints["closed_date"] > AS_OF)]) > 0
fee_complaint = count(complaints[complaints["category"] == "Fee complaint"]) > 0

interactions["day"] = interactions["interaction_datetime"].dt.normalize()
negative_90 = count(interactions[(interactions["sentiment"] == "Negative")
                                 & (interactions["day"] > AS_OF - pd.Timedelta(days=90))
                                 & (interactions["day"] <= AS_OF)])

dormant_account = count(accounts[accounts["status"] == "Dormant"]) > 0
products = (count(accounts[accounts["status"] == "Open"])
            + count(cards[cards["status"] == "Active"]) + count(loans))
salaried = count(recent[recent["txn_type"] == "salary_credit"]) > 0
age = ((AS_OF - customers["date_of_birth"]).dt.days / 365.25).to_numpy()

# --- score de risque (hypothèses de simulation) et tirage
score = (1.3 * drop_intensity
         + 0.8 * np.clip(days_since / 60, 0, 1.5)
         + 0.9 * open_complaint
         + 0.4 * np.minimum(negative_90, 2)
         + 0.5 * dormant_account
         + 0.4 * (products <= 1)
         + 0.3 * (age < 30)
         - 0.3 * salaried
         + rng.normal(0, 0.8, len(ids)))                      # part inexpliquée

# on tire exactement TARGET_COUNT clients, avec une probabilité proportionnelle à exp(score)
weights = np.exp(score)
churned = np.zeros(len(ids), dtype=bool)
churned[rng.choice(len(ids), size=TARGET_COUNT, replace=False, p=weights / weights.sum())] = True

# --- raison et date de départ
reason = np.select(
    [churned & fee_complaint, churned & open_complaint, churned & (drop_intensity > 0.5)],
    ["Frais", "Qualité de service", "Inactivité"],
    default="Concurrent",
)
span = (OUTCOME_END - OUTCOME_START).days
dates = OUTCOME_START + pd.to_timedelta(rng.integers(0, span + 1, len(ids)), unit="D")

out = pd.DataFrame({"customer_id": ids, "attrition_date": dates, "attrition_reason": reason})[churned]
Path("data/synthetic").mkdir(parents=True, exist_ok=True)
out.sort_values("attrition_date").to_csv("data/synthetic/customer_attrition.csv", index=False)
print(f"{len(out)} clients partis sur {len(ids)} ({len(out) / len(ids):.0%})")
print(out["attrition_reason"].value_counts().to_dict())