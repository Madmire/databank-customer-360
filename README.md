# dataBank CI : Customer 360

Pipeline d'analytique pour dataBank CI : des tables sources (Excel) à un tableau de bord Superset, en passant par un modèle en étoile, une table « client 360 » et une couche de métriques.

Documents associés : `docs/writeup.md` (hypothèses, architecture, limites), `docs/executive_recommendations.md` (recommandations), `docs/data_quality.md` (anomalies relevées), `docs/screenshots/` (captures du tableau de bord).

## Contenu du dépôt

```
data/
  [fichier source].xlsx        tables sources
  synthetic/                   données simulées (sessions digitales, départs)
load_raw.py                    charge Excel et CSV dans DuckDB (schéma raw)
generate_digital_sessions.py   simulation des sessions digitales (graine 42)
generate_attrition.py          simulation des départs (graine 7)
export_for_superset.py         copie les tables finales pour Superset
check_counts.py                contrôle du nombre de lignes des faits
dbt_project/                   staging, intermediate, marts, semantic, seeds, tests
superset/                      docker-compose.databank.yml, export du dashboard (.zip)
mcp_server/                    serveur MCP en lecture seule (outils pour un assistant IA)
docs/                          note de synthèse, recommandations, qualité des données
```

## Prérequis

- Python 3.11 ou plus (DuckDB 2.0 l'exige ; testé en Python 3.12)
- Docker Desktop (pour Superset uniquement)
- Git

## Installation

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install dbt-core==1.12.7 dbt-duckdb==1.11.1 duckdb==2.0.1 dbt-metricflow pandas openpyxl "mcp>=1.0,<2"
```

## Reconstruire toute la base, de zéro

Depuis la racine du projet :

```powershell
# 1. Supprimer l'ancienne base (si elle existe)
Remove-Item data\databank.duckdb -ErrorAction SilentlyContinue

# 2. Régénérer les données simulées (reproductible : graines fixes)
python generate_digital_sessions.py
python generate_attrition.py

# 3. Charger les sources dans DuckDB (schéma raw)
python load_raw.py

# 4. Construire les modèles et lancer les tests
cd dbt_project
dbt deps
dbt seed --profiles-dir .
dbt build --profiles-dir .

# 5. Valider la couche sémantique
mf validate-configs
mf query --metrics customers,active_customers,at_risk_customers,high_value_at_risk_customers
cd ..
```

Résultats attendus : `dbt build` sans erreur (un test d'avertissement est volontaire : 31 offres envoyées sans consentement), et la requête `mf query` renvoie **140, 116, 41, 9**.

Contrôle des volumes : `python check_counts.py` doit afficher 4419, 194, 42 et 130 lignes pour les tables de faits.

## Tableau de bord Superset

Superset tourne dans Docker et lit une **copie en lecture seule** des tables finales, pour ne pas bloquer dbt.

```powershell
# 1. Exporter les tables finales
python export_for_superset.py
```

Le fichier est écrit dans un ancien format de stockage : dbt utilise DuckDB 2.0, alors que l'image Superset embarque une version 1.x.

```powershell
# 2. Récupérer Superset (en dehors du dépôt, par exemple C:\superset)
cd C:\
git clone --depth=1 https://github.com/apache/superset.git
cd superset
$env:TAG = "5.0.0"
git fetch --depth=1 origin tag $TAG
git checkout $TAG
```

Copie `superset/docker-compose.databank.yml` du dépôt dans le dossier de Superset, et adapte le chemin Windows qu'il contient (le dossier `data/superset` de ton dépôt, monté en lecture seule).

```powershell
# 3. Démarrer
docker compose -f docker-compose-image-tag.yml -f docker-compose.databank.yml up
```

Attends la fin du démarrage, puis ouvre `http://localhost:8088` (identifiant `admin`, mot de passe `admin`). Les services `superset_worker` et `superset_worker_beat` peuvent afficher une erreur `psycopg2` : elle est sans effet ici.

```powershell
# 4. Installer le pilote DuckDB dans le conteneur (à refaire si le conteneur est recréé)
docker exec superset_app uv pip install --python /app/.venv/bin/python "duckdb<2" duckdb-engine
docker restart superset_app
```

5. Dans Superset : **Settings → Database Connections → + Database → Other**. Nom : `databank_marts`. Adresse :

```
duckdb:////app/databank/databank_marts.duckdb
```

Dans **Advanced → Other → Engine Parameters** :

```json
{"connect_args": {"read_only": true, "config": {"autoload_known_extensions": false, "autoinstall_known_extensions": false}}}
```

Sans cette option, DuckDB tente de charger une extension cloud et la connexion échoue.

6. **Dashboards → Import** : charger `superset/dashboard_export.zip` et rattacher la base `databank_marts` si Superset le demande. Si l'import échoue, recréer les jeux de données (`mart_customer_360`, `mart_flag_backtest`, `mart_next_best_offers`, `fct_complaints`, `fct_offers`, `txn_with_channel`) puis les métriques décrites dans `docs/writeup.md`.

## Contrôles qualité

- 145 tests de données dbt (unicité, non-nullité, valeurs acceptées, cohérence des règles).
- Test volontairement en avertissement : offres envoyées sans consentement.
- Couche sémantique validée par `mf validate-configs`.
- Valeurs de référence des métriques contrôlées dans Superset : 140 clients, 116 actifs, 41 à risque, 9 à forte valeur à risque, 88 éligibles.

## Dictionnaire de données

Généré par dbt :

```powershell
cd dbt_project
dbt docs generate --profiles-dir .
dbt docs serve --profiles-dir .
```

## Dépannage (Windows)

- **« L'exécution de scripts est désactivée »** à l'activation de l'environnement : `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`, puis relancer l'activation.
- **« pip.exe » ou « dbt.exe » bloqué par une stratégie de contrôle d'application** : passer par Python, par exemple `python -m pip install ...` ou `python -c "from dbt.cli.main import cli; cli()" build --profiles-dir .`.
- **Délai d'attente de pip** : ajouter `--default-timeout=120 --retries 10`.

## Limites connues

Voir `docs/writeup.md`, section 8. En bref : données simulées pour les sessions et les départs, échantillon de 140 clients, métriques dupliquées entre MetricFlow et Superset, pilote DuckDB à installer à la main dans Superset et sans authentification pour le serveur MCP (usage local)

## Démonstration Dashboard

https://drive.google.com/file/d/1o6l1ZWEUZY9Y0Ex_heCHM5xCS7NBEZFV/view?usp=drive_link



## Interface IA (serveur MCP)

Un serveur MCP (`mcp_server/server.py`) expose les données à un assistant IA, en lecture seule.
Il n'embarque aucun modèle : il fournit des outils fixes, au lieu de laisser l'assistant écrire du SQL.

| Outil | Rôle |
|---|---|
| `get_portfolio_kpis` | KPI du portefeuille (clients, actifs, à risque, éligibles, encours) |
| `get_customer_360(customer_id)` | Fiche d'un client : flags, raisons de risque, meilleure offre |
| `list_high_value_at_risk(limit)` | Clients à forte valeur et à risque |
| `list_offers(offer, limit)` | Clients éligibles et offre recommandée |
| `list_metrics` | Métriques de la couche sémantique MetricFlow |
| `query_metric(metric, group_by)` | Calcule une métrique MetricFlow (définition unique) |

Garde-fous : base ouverte en lecture seule, requêtes paramétrées, résultats limités à 100 lignes,
métriques choisies dans une liste validée, aucune donnée personnelle directe (nom, genre, revenu).

Prérequis : `dbt build` puis `dbt parse` (génère le manifeste sémantique) et `python -m pip install "mcp>=1.0,<2"`.
Test : `python mcp_server/test_client.py`

Limites : `query_metric` lance MetricFlow en sous-processus (quelques secondes par appel) ;
les définitions des métriques ne sont pas toutes décrites ; pas d'authentification (usage local).


Démonstration : `docs/screenshots/Demo_MCP.pdf` (assistant interrogeant les données via le serveur MCP).

Branchement dans un client MCP de bureau : ajouter le bloc suivant à la clé `mcpServers`
du fichier de configuration du client (chemins à adapter), puis redémarrer l'application.

    "databank": {
      "command": "<chemin>\\.venv\\Scripts\\python.exe",
      "args": ["<chemin>\\mcp_server\\server.py"]
    }