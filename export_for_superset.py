"""Copie les tables finales dans un fichier DuckDB dédié, lu par Superset en lecture seule.

Le fichier est écrit dans un ancien format de stockage (v1.0.0) pour rester lisible
par la version de DuckDB embarquée dans Superset (Python 3.10, DuckDB 1.x).
"""
from pathlib import Path

import duckdb

SOURCE = "data/databank.duckdb"
TARGET = Path("data/superset/databank_marts.duckdb")
TABLES = [
    "mart_customer_360", "mart_next_best_offers", "mart_flag_backtest",
    "dim_customer", "dim_account", "dim_branch", "dim_channel", "dim_date",
    "fct_transactions", "fct_interactions", "fct_complaints", "fct_offers",
]

TARGET.parent.mkdir(parents=True, exist_ok=True)
TARGET.unlink(missing_ok=True)

con = duckdb.connect()
con.execute(f"attach '{SOURCE}' as src (read_only)")
con.execute(f"attach '{TARGET.as_posix()}' as tgt (storage_version 'v1.0.0')")
for table in TABLES:
    con.execute(f"create table tgt.main.{table} as select * from src.main.{table}")
    print(table, con.execute(f"select count(*) from tgt.main.{table}").fetchone()[0])
con.close()