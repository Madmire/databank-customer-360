# dataBank CI Customer 360 : note de synthèse

## 1. Objectif

Construire une vue unique du client à partir des dix tables sources (Excel), pour répondre à quatre questions métier : qui est actif, qui risque de partir, à qui proposer quoi, et quel client examiner en priorité. Le livrable est un pipeline reproductible, un modèle de données testé, une couche de métriques et un tableau de bord Superset en six onglets.

## 2. Architecture

```
Excel (10 tables) + CSV simulés
   → load_raw.py → DuckDB, schéma raw
   → dbt staging (vues : renommage, typage)
   → dbt intermediate (agrégats par client : activité, produits, service, crédit, offres)
   → dbt marts : schéma en étoile (5 dimensions, 4 tables de faits)
   → mart_customer_360 (1 ligne par client, indicateurs métier)
       + mart_next_best_offers + mart_flag_backtest
   → couche sémantique MetricFlow (2 modèles sémantiques, 21 métriques)
   → copie en lecture seule → Superset (Docker)
```

**Pourquoi ces choix.** DuckDB et dbt Core tournent en local, sans infrastructure : n'importe qui peut reconstruire le projet. Le schéma en étoile sépare les événements (faits) du contexte (dimensions). Les agrégats par client sont calculés une fois dans la couche intermédiaire, puis réutilisés par la table finale. Le projet compte 30 modèles et 145 tests de données ; la configuration sémantique est validée par `mf validate-configs` (0 erreur, y compris contre l'entrepôt).

## 3. Règles métier

La date de référence est fixée au **31/12/2025** (fin des données), pour que les résultats soient reproductibles. Tous les seuils sont des variables dbt, modifiables sans toucher au code.

- **Client actif** : au moins 3 transactions sur 90 jours et un compte ouvert (116 clients).
- **Forte valeur** : encours total au-dessus du 80ᵉ percentile (28 clients).
- **Baisse d'activité** : transactions des 90 derniers jours inférieures à 50 % de celles des 90 jours précédents (avec au moins 3 transactions avant).
- **Client à risque** : au moins un signal parmi baisse d'activité, plainte ouverte, interaction négative sur 90 jours (41 clients). **Forte valeur à risque** : les deux conditions réunies (9 clients).
- **Éligibilité à une vente croisée** : consentement marketing, compte ouvert, pas de retard de paiement, pas de plainte ouverte, et au moins une lacune produit (carte, prêt ou épargne). 88 clients.
- **Meilleure offre**, par ordre de priorité : prêt personnel (réservé aux clients avec un salaire crédité sur 90 jours), carte, épargne, activation digitale. Sur 88 éligibles, 82 reçoivent une offre ; les 6 autres n'ont que le prêt comme lacune et pas de salaire crédité : aucune offre ne leur est proposée. Ce choix est volontairement prudent.
- **Digital** : un client est engagé s'il a au moins 3 transactions digitales sur 90 jours (mesuré sur les transactions, pas sur les indicateurs du profil).

## 4. Hypothèses et données simulées

Les données fournies n'avaient ni sessions digitales, ni départs, ni catalogue produit. Je les ai simulées avec une graine fixe (reproductible) :

- **Sessions digitales** : 10 035 sessions. Parmi les clients « dormants » en digital, la moitié cesse de se connecter sur les 90 derniers jours : c'est une hypothèse, pas une observation.
- **Départs** : 13 clients entre janvier et mars 2026, tirés selon un score lié aux signaux de risque (baisse d'activité, ancienneté de la dernière transaction, plainte ouverte, interactions négatives...).
- **Revenus par produit** : prêt personnel 250 000 XOF, carte 40 000, épargne 30 000, activation digitale 15 000. Ordres de grandeur.

## 5. Tableau de bord (Superset)

Six onglets : **Portefeuille** (base clients, encours, produits), **Engagement digital** (profils d'usage, part des transactions digitales, évolution), **Rétention et risque** (clients à risque, liste de priorité, backtest), **Ventes croisées** (clients éligibles, offres, lacunes des clients à forte valeur), **Customer 360** (fiche individuelle filtrée par client) et **Recommandations**. Les métriques principales sont recréées dans Superset avec les mêmes noms que la couche MetricFlow et ont été contrôlées contre les valeurs de référence (140, 116, 41, 9, 88...).

## 6. MCP 

Un serveur MCP en lecture seule expose 6 outils (KPI, fiche client, offres, métriques MetricFlow) à un assistant IA.

## 7. Résultats principaux

- 140 clients, 82,9 % actifs, 2,13 produits par client, 425 M XOF d'encours.
- 41 clients à risque (29,3 %), dont 9 à forte valeur, qui pèsent 81,2 M XOF (19,1 % de l'encours). La tranche 35-44 ans concentre 19 des 41.
- 40 % des clients sont engagés en digital ; 28,2 % des transactions sont digitales, une part stable dans le temps (la hausse du volume reflète la croissance de la base de comptes).
- 88 clients éligibles aux ventes croisées, 82 avec une offre ; potentiel estimé 11,4 M XOF ; conversion historique 26,9 %.
- Sur 9 clients à forte valeur actifs en digital avec une lacune produit, 4 n'ont pas d'offre (3 faute de consentement, 1 plainte ouverte).

Les recommandations détaillées sont dans `docs/executive_recommendations.md`.

## 8. Qualité des données

Les anomalies relevées (indicateur de salaire peu fiable, indicateurs digitaux du profil contredits par le comportement, 31 offres envoyées sans consentement, offres incohérentes avec leur produit visé, dates futures, canal SMS absent, plaintes non rattachables aux interactions) et leur traitement sont détaillés dans `docs/data_quality.md`.

## 9. Réponses aux questions d'acceptation

**1. Quels clients paraissent sains mais montrent des signes précoces de départ ?**
29 clients sont actifs (compte ouvert, au moins 3 transactions sur 90 jours) tout en étant à risque, soit 25 % des 116 actifs. Leurs signaux : 15 interactions négatives, 8 plaintes ouvertes, 7 baisses d'activité (un client peut cumuler plusieurs signaux). Ce sont les premiers à appeler, avant que l'activité ne s'effondre. La liste est dans l'onglet « Rétention et risque ».

**2. Quels clients prioriser pour un prêt personnel ou une carte ?**
88 clients sont éligibles (consentement marketing, compte ouvert, aucun retard de paiement ni plainte ouverte, au moins une lacune produit). 82 ont une offre : prêt personnel s'ils ont un salaire crédité sur 90 jours, sinon carte, épargne ou activation digitale. Les 6 autres n'ont que le prêt comme lacune et pas de salaire crédité : on ne leur propose rien.

**3. Quelles lacunes produit chez les clients à forte valeur actifs en digital ?**
9 clients sont concernés (forte valeur, actifs en digital, au moins une lacune parmi carte, prêt et épargne). 4 n'ont aucune offre : 3 faute de consentement marketing, 1 à cause d'une plainte ouverte. Le consentement est donc le premier frein commercial sur cette cible.

**4. Quelles plaintes sont les plus associées à une baisse d'activité ou à une adoption plus faible ?**
Sur les 42 plaintes (une par client), l'association avec la baisse d'activité est faible : l'activité moyenne de l'ensemble des clients progresse (9,2 transactions sur 90 jours contre 7,4 avant). Seule la catégorie « Service quality » (9 plaintes) ne progresse pas (5,4 contre 5,6) et affiche la plus forte part de clients en baisse (2 sur 9, contre 14 % pour tous les clients). Côté adoption, les clients ayant déposé des plaintes « Service quality », « Transfer delay », « Card dispute » ou « ATM issue » détiennent moins de produits (1,75 à 1,89 contre 2,13 en moyenne), alors que ceux de « Fee complaint » en détiennent plus (2,83). Les effectifs sont très petits (4 à 9 plaintes par catégorie) : c'est une piste à confirmer, pas une relation de cause à effet.

**5. Comment expliquer pourquoi un client est signalé ?**
Chaque flag a une raison lisible : `risk_reasons` (baisse d'activité, plainte ouverte, interaction négative) et `next_best_offer_reason` (par exemple « Salaire crédité sur 90j, aucun prêt, aucun retard de paiement »). L'onglet « Customer 360 » les affiche pour un client choisi, avec ses produits, ses transactions et ses offres. Le serveur MCP les expose aussi à un assistant.

**6. Quelles données supplémentaires amélioreraient les recommandations ?**
Les vrais départs (date et motif) pour valider le score de risque, les journaux réels de connexion, la marge par produit, l'historique du consentement marketing et un identifiant commun entre plaintes et interactions.

## 10. Limites

- **Échantillon minuscule** : 140 clients et 13 départs simulés. Les départs sont générés à partir des mêmes signaux que ceux testés : le backtest (le signal « à risque » repère 8 départs sur 13, précision 19,5 %, lift 2,1) vérifie la mécanique du calcul, il ne valide pas la capacité prédictive. Le lift de « forte valeur à risque » (5,98) repose sur 9 clients.
- **Deux définitions des métriques** : Superset ne lit pas MetricFlow, donc les métriques principales sont recréées dans Superset. Elles ont été contrôlées contre les valeurs de référence, mais peuvent diverger si l'une est modifiée.
- **Superset** : le pilote DuckDB s'installe à la main dans le conteneur, et le fichier est exporté dans un ancien format de stockage (DuckDB 2.0 en local, 1.x dans l'image Superset).
- **Photo à une date** : pas de modèles incrémentaux, pas d'orchestration.

## 11. Prochaines étapes

1. Remplacer les données simulées par de vraies données de départs et de connexion.
2. Avec de vraies étiquettes, entraîner un modèle de risque et le comparer aux règles actuelles.
3. Orchestrer le pipeline et lancer les tests à chaque modification (intégration continue).
4. Brancher Superset sur la couche sémantique, pour une seule définition des métriques.