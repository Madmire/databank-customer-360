"""Serveur MCP en lecture seule sur les marts dataBank (Customer 360)."""
import csv
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import duckdb
from mcp.server.fastmcp import FastMCP

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / "data" / "databank.duckdb"
PROJECT_DIR = ROOT / "dbt_project"
MANIFEST = PROJECT_DIR / "target" / "semantic_manifest.json"

mcp = FastMCP("databank-customer360")

CUSTOMER_COLUMNS = (
    "customer_id, segment, age_band, city, is_active, is_high_value, is_at_risk, "
    "is_high_value_at_risk, is_cross_sell_eligible, risk_reasons, next_best_offer, "
    "next_best_offer_reason, total_balance_xof, products_held, open_accounts, "
    "active_cards, loans, txn_90d, digital_txn_90d, open_complaints, "
    "is_salaried, is_digitally_engaged, is_marketing_opt_in"
)


def _query(sql: str, params: list | None = None) -> list[dict]:
    con = duckdb.connect(str(DB_PATH), read_only=True)
    try:
        cur = con.execute(sql, params or [])
        cols = [c[0] for c in cur.description]
        return [
            dict(zip(cols, [str(v) if hasattr(v, "isoformat") else v for v in row]))
            for row in cur.fetchall()
        ]
    finally:
        con.close()


@mcp.tool()
def get_portfolio_kpis() -> dict:
    """Indicateurs clés du portefeuille à la date de référence (31/12/2025)."""
    return _query("""
        select
            count(*)                                            as customers,
            count(*) filter (where is_active)                   as active_customers,
            count(*) filter (where is_at_risk)                  as at_risk_customers,
            count(*) filter (where is_high_value_at_risk)       as high_value_at_risk,
            count(*) filter (where is_cross_sell_eligible)      as cross_sell_eligible,
            count(*) filter (where next_best_offer is not null) as with_offer,
            sum(total_balance_xof)                              as total_balance_xof
        from main.mart_customer_360
    """)[0]


@mcp.tool()
def get_customer_360(customer_id: str) -> dict:
    """Fiche Customer 360 d'un client (ex. 'C0004'), sans données personnelles
    directes (nom, genre, revenu) : flags, raisons de risque, meilleure offre."""
    rows = _query(
        f"select {CUSTOMER_COLUMNS} from main.mart_customer_360 where customer_id = ?",
        [customer_id],
    )
    return rows[0] if rows else {"error": f"Client {customer_id} introuvable"}


@mcp.tool()
def list_high_value_at_risk(limit: int = 20) -> list[dict]:
    """Clients à forte valeur et à risque, triés par encours décroissant."""
    return _query("""
        select customer_id, total_balance_xof, risk_reasons
        from main.mart_customer_360
        where is_high_value_at_risk
        order by total_balance_xof desc
        limit ?
    """, [min(limit, 100)])


@mcp.tool()
def list_offers(offer: str | None = None, limit: int = 20) -> list[dict]:
    """Clients éligibles avec leur meilleure offre. Filtre optionnel : 'Personal loan',
    'Card', 'Savings product' ou 'Digital activation'."""
    return _query("""
        select customer_id, next_best_offer, next_best_offer_reason
        from main.mart_customer_360
        where next_best_offer is not null
          and (? is null or next_best_offer = ?)
        order by customer_id
        limit ?
    """, [offer, offer, min(limit, 100)])


def _metric_names() -> dict:
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    return {m["name"]: m.get("description") for m in data.get("metrics", [])}


@mcp.tool()
def list_metrics() -> list[dict]:
    """Métriques de la couche sémantique MetricFlow (définition unique, validée)."""
    return [{"name": n, "description": d} for n, d in sorted(_metric_names().items())]


@mcp.tool()
def query_metric(metric: str, group_by: str | None = None) -> list[dict]:
    """Calcule une métrique MetricFlow, éventuellement groupée (ex. group_by='customer__segment').
    Utiliser list_metrics pour connaître les noms valides."""
    if metric not in _metric_names():
        return [{"error": f"Métrique inconnue : {metric}. Voir list_metrics."}]
    if group_by and not re.fullmatch(r"[A-Za-z0-9_]+", group_by):
        return [{"error": "group_by invalide"}]
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "result.csv"
        cmd = [sys.executable, "-c", "from dbt_metricflow.cli.main import cli; cli()",
               "query", "--metrics", metric, "--csv", str(out)]
        if group_by:
            cmd += ["--group-by", group_by]
        run = subprocess.run(
            cmd, cwd=PROJECT_DIR, capture_output=True, text=True, timeout=60,
            encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL,
            env={**os.environ, "DBT_SEND_ANONYMOUS_USAGE_STATS": "false", "DO_NOT_TRACK": "1",
                 "PYTHONUTF8": "1", "PYTHONIOENCODING": "utf-8"},
        )
        if run.returncode != 0 or not out.exists():
            msg = run.stderr or run.stdout
            return [{"error": msg[:300] + " ... " + msg[-300:]}]
        with open(out, newline="", encoding="utf-8") as f:
            return list(csv.DictReader(f))[:100]


if __name__ == "__main__":
    mcp.run()