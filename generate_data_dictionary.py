"""Génère docs/data_dictionary.md et docs/modeling_diagram.md
à partir de la base DuckDB et du manifeste dbt (descriptions et tests de relation).

Usage (depuis la racine, après `dbt build`) :
    python generate_data_dictionary.py
"""
import json
import re
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent
DB = ROOT / "data" / "databank.duckdb"
MANIFEST = ROOT / "dbt_project" / "target" / "manifest.json"
DOCS = ROOT / "docs"

LAYERS = [
    ("Dimensions", "dim_", "Contexte : qui, où, quand, par quel canal."),
    ("Faits", "fct_", "Événements : transactions, interactions, plaintes, offres."),
    ("Marts analytiques", "mart_", "Tables prêtes pour l'analyse et le dashboard."),
]


def load_columns() -> dict:
    con = duckdb.connect(str(DB), read_only=True)
    rows = con.execute(
        """select table_name, column_name, data_type
           from information_schema.columns
           where table_schema = 'main'
           order by table_name, ordinal_position"""
    ).fetchall()
    con.close()
    tables: dict = {}
    for table, col, dtype in rows:
        tables.setdefault(table, []).append((col, dtype))
    return tables


def load_manifest() -> dict:
    return json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {}


def descriptions(manifest: dict) -> dict:
    out = {}
    for node in manifest.get("nodes", {}).values():
        if node.get("resource_type") == "model":
            out[node["name"]] = {
                "description": node.get("description", ""),
                "columns": {c: v.get("description", "") for c, v in node.get("columns", {}).items()},
            }
    return out


def clean(text: str) -> str:
    return " ".join((text or "").split()).replace("|", "/")


def build_dictionary(tables: dict, desc: dict) -> str:
    lines = ["# Dictionnaire de données", "",
             "Généré par `generate_data_dictionary.py` depuis la base DuckDB et le manifeste dbt.", ""]
    for title, prefix, intro in LAYERS:
        names = sorted(t for t in tables if t.startswith(prefix))
        if not names:
            continue
        lines += [f"## {title}", "", intro, ""]
        for name in names:
            info = desc.get(name, {"description": "", "columns": {}})
            lines += [f"### `{name}`", ""]
            if info["description"]:
                lines += [clean(info["description"]), ""]
            lines += ["| Colonne | Type | Description |", "|---|---|---|"]
            for col, dtype in tables[name]:
                lines.append(f"| `{col}` | {dtype} | {clean(info['columns'].get(col, ''))} |")
            lines.append("")
    return "\n".join(lines)


def find_edges(tables: dict, manifest: dict) -> list:
    edges = set()
    # 1. tests de relation dbt (source la plus fiable)
    for node in manifest.get("nodes", {}).values():
        meta = node.get("test_metadata") or {}
        if node.get("resource_type") == "test" and meta.get("name") == "relationships":
            kw = meta.get("kwargs", {})
            match = re.search(r"ref\('([^']+)'\)", kw.get("to", ""))
            attached = (node.get("attached_node") or "").split(".")[-1]
            if match and attached:
                edges.add((match.group(1), attached, kw.get("field", "")))
    # 2. complément : une dimension relie ce qui porte sa première colonne (sa clé)
    for dim in (t for t in tables if t.startswith("dim_")):
        key = tables[dim][0][0]
        for other, cols in tables.items():
            if other != dim and any(c == key for c, _ in cols):
                edges.add((dim, other, key))
    # le diagramme ne montre que le schéma en étoile (dimensions et faits)
    star = lambda t: t.startswith(("dim_", "fct_"))
    return sorted(e for e in edges if star(e[0]) and star(e[1]) and e[0] in tables and e[1] in tables)


def build_diagram(tables: dict, edges: list) -> str:
    er = ["erDiagram"]
    for dim, other, key in edges:
        er.append(f"    {dim} ||--o{{ {other} : \"{key}\"")
    return "\n".join([
        "# Diagramme de modélisation", "",
        "Schéma en étoile : les dimensions décrivent le contexte, les faits enregistrent les événements, "
        "les marts assemblent le tout pour l'analyse.", "",
        "## Relations entre les tables", "",
        "```mermaid", *er, "```", "",
        "## Flux de données", "",
        "```mermaid",
        "flowchart LR",
        "    A[Excel + CSV simulés] --> B[raw : DuckDB]",
        "    B --> C[staging : vues]",
        "    C --> D[intermediate : int_customer_*]",
        "    D --> E[marts : dim_, fct_, mart_]",
        "    E --> F[Copie lecture seule]",
        "    F --> G[Superset]",
        "    E --> H[MetricFlow : 21 métriques]",
        "    E --> I[Serveur MCP]",
        "```", "",
    ])


def main() -> None:
    DOCS.mkdir(exist_ok=True)
    tables = load_columns()
    manifest = load_manifest()
    (DOCS / "data_dictionary.md").write_text(build_dictionary(tables, descriptions(manifest)), encoding="utf-8")
    edges = find_edges(tables, manifest)
    (DOCS / "modeling_diagram.md").write_text(build_diagram(tables, edges), encoding="utf-8")
    print(f"{len(tables)} tables, {len(edges)} relations -> docs/data_dictionary.md, docs/modeling_diagram.md")


if __name__ == "__main__":
    main()