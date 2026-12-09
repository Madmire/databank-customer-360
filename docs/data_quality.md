# dataBank CI : rapport qualité des données

**Périmètre :** les 10 tables sources (140 clients) et les données simulées ajoutées. Pour chaque anomalie : ce qu'on a constaté, l'effet sur l'analyse, et le traitement retenu.

## Anomalies relevées

| # | Anomalie | Constat | Effet sur l'analyse | Traitement retenu |
|---|---|---|---|---|
| 1 | Indicateur de salaire du profil | Ne correspond pas aux crédits de salaire observés dans les transactions | Fausserait l'éligibilité au prêt personnel | Salaire mesuré sur les transactions : `is_salaried` = au moins 1 crédit de salaire sur 90 jours |
| 2 | Indicateurs digitaux du profil | Contredisent le comportement réel (clients « actifs » en ligne sans transaction digitale) | Fausserait l'engagement digital | Engagement mesuré sur les transactions (3 transactions digitales minimum sur 90 jours) et sur les sessions |
| 3 | Offres envoyées sans consentement | 31 offres envoyées à des clients sans consentement marketing | Risque de conformité | Test dbt en avertissement ; l'éligibilité aux ventes croisées exige le consentement |
| 4 | Type d'offre et produit visé incohérents | Par exemple `offer_type` = Personal loan avec `product_target` = Travel Card | Les statistiques par produit ne sont pas fiables | Le produit visé n'est pas utilisé dans les calculs ; l'offre recommandée est recalculée par règles |
| 5 | Dates futures | Cartes et prêt avec une date postérieure à la date de référence (31/12/2025) | Surcompterait les produits détenus | Une carte compte comme active seulement si elle est émise avant la date de référence |
| 6 | Clients actifs sans compte ouvert | 4 clients ont au moins 3 transactions récentes mais seulement des comptes dormants | Gonflait le nombre de clients actifs | Un client actif doit avoir un compte ouvert (120 clients passent à 116) |
| 7 | Champs texte peu informatifs | Libellés de plaintes et d'interactions pauvres en contenu | Impossible d'analyser les motifs | Non utilisés ; seuls la catégorie, la gravité et le statut le sont |
| 8 | Plaintes non rattachables aux interactions | Aucun identifiant commun entre les deux tables | On ne peut pas relier une plainte à un échange | Plaintes et interactions analysées séparément |
| 9 | Canal SMS absent | Le SMS apparaît dans les données mais pas dans la table des canaux | Les jointures perdraient ces lignes | Table de correspondance (seed) et ajout du canal CH08 « Messaging » dans `dim_channel` |
| 10 | Clients sans produit | 2 clients n'ont aucun produit (`products_held` = 0) | Peu d'effet, mais cas à connaître | Conservés dans la base de 140 ; non actifs |
| 11 | Comptes très récents | Les comptes ont entre 1 et 23 mois d'ancienneté | Le volume de transactions croît mécaniquement avec la base ; les tranches d'ancienneté sont inutilisables | Lecture en **part** (par exemple part digitale) plutôt qu'en volume |
| 12 | Plaintes sans date de clôture | Une plainte est « ouverte » si elle n'est pas clôturée à la date de référence | Dépend de la date choisie | Ouverte = clôture vide ou postérieure au 31/12/2025 |

## Points de conception à connaître (pas des erreurs de données)

- **6 clients éligibles sans offre** : leur seule lacune est le prêt, réservé aux clients avec un salaire crédité sur 90 jours. Règle volontairement prudente.
- **Éligibilité** : exige consentement, compte ouvert, pas de retard de paiement, pas de plainte ouverte. Un client avec consentement peut donc être exclu (exemple : C0136, plainte ouverte).

## Données ajoutées (simulées)

Sessions digitales, départs et revenus par produit sont **simulés ou estimés** (graine fixe, reproductibles) : voir `docs/writeup.md`, section 4.
