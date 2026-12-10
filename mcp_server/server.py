"""Serveur MCP en lecture seule sur les marts dataBank (Customer 360)."""
from pathlib import Path

import duckdb
from mcp.server.fastmcp import FastMCP

DB_PATH = Path(__file__).resolve().parents[1] / "data" / "databank.duckdb"
mcp = FastMCP("databank-customer360")


def _query(sql: str, params: list | None = None) -> list[dict]:
    con = duckdb.connect(str(DB_PATH), read_only=True)
    try:
        cur = con.execute(sql, params or [])
        cols = [c[0] for c in cur.description]
        return [dict(zip(cols, [str(v) if hasattr(v, "isoformat") else v for v in row]))
                for row in cur.fetchall()]
    finally:
        con.close()


@mcp.tool()
def get_portfolio_kpis() -> dict:
    """Indicateurs clés du portefeuille à la date de référence (31/12/2025)."""
    return _query("""
        select
            count(*)                                          as customers,
            count(*) filter (where is_active)                 as active_customers,
            count(*) filter (where is_at_risk)                as at_risk_customers,
            count(*) filter (where is_high_value_at_risk)     as high_value_at_risk,
            count(*) filter (where is_cross_sell_eligible)    as cross_sell_eligible,
            count(*) filter (where next_best_offer is not null) as with_offer,
            sum(total_balance_xof)                            as total_balance_xof
        from main.mart_customer_360
    """)[0]


CUSTOMER_COLUMNS = (
    "customer_id, segment, age_band, city, is_active, is_high_value, is_at_risk, "
    "is_high_value_at_risk, is_cross_sell_eligible, risk_reasons, next_best_offer, "
    "next_best_offer_reason, total_balance_xof, products_held, open_accounts, "
    "active_cards, loans, txn_90d, digital_txn_90d, open_complaints, "
    "is_salaried, is_digitally_engaged, is_marketing_opt_in"
)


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


if __name__ == "__main__":
    mcp.run()