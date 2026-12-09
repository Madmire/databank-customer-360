# dataBank CI : recommandations exécutives

**Périmètre :** 140 clients, données arrêtées au 31/12/2025. Chiffres issus de la table `mart_customer_360` et du tableau de bord Superset.

## En bref

La base est saine en apparence : **82,9 % de clients actifs** (116 sur 140) et 2,13 produits par client pour 425 M XOF d'encours. Mais **29,3 % des clients (41)** présentent au moins un signal de risque, dont **9 clients à forte valeur** qui pèsent **81,2 M XOF, soit 19,1 % de l'encours**. Le potentiel commercial identifié est de **11,4 M XOF** (estimation fondée sur des hypothèses, voir « Limites »).

## Cinq recommandations

**1. Appeler en priorité les 9 clients à forte valeur à risque.**
Ils pèsent 81,2 M XOF, soit 19,1 % de l'encours : leur départ coûterait bien plus que celui d'un client moyen. Action : un appel conseiller sous 15 jours, avec le motif du signal (baisse d'activité, plainte ouverte ou interaction négative) en main. Indicateur de suivi : nombre de ces clients encore actifs 90 jours plus tard.

**2. Proposer un prêt personnel puis une carte aux clients éligibles.**
88 clients sont éligibles à une vente croisée, dont 82 ont une offre recommandée avec un consentement marketing valide (les 6 autres n'ont que le prêt comme lacune, sans salaire crédité). Ordre de priorité : prêt personnel, carte, épargne, activation digitale. Potentiel estimé : 11,4 M XOF. Conversion actuelle : **26,9 %** (35 offres acceptées sur 130). Indicateur : taux de conversion par type d'offre.

**3. Convertir les clients à forte valeur actifs en digital qui n'ont pas un panier de produits complet.**
9 clients sont concernés (forte valeur, actifs en digital, au moins une lacune parmi carte, prêt ou épargne). 4 n'ont aucune offre : 3 faute de consentement marketing, 1 à cause d'une plainte ouverte. L'engagement digital est de 40 % (56 clients) et 28,2 % des transactions sont digitales ; les 18-24 ans sont les plus engagés (environ deux tiers, sur 15 clients seulement). Indicateur : part des transactions digitales.

**4. Régulariser le consentement avant d'élargir les campagnes.**
31 offres ont déjà été envoyées à des clients sans consentement marketing : c'est un risque de conformité. Action : bloquer l'envoi sans consentement dans l'outil de campagne, et collecter le consentement des clients à forte valeur concernés (3 parmi les 9 cibles de la recommandation 3).

**5. Clôturer les 8 plaintes ouvertes, en commençant par les clients à forte valeur.**
Une plainte ouverte est un motif de départ évitable, et elle exclut le client des offres commerciales. Indicateur : nombre de plaintes ouvertes et délai moyen de résolution.

## Limites à connaître

- Les **sessions digitales** et les **départs** (13 clients entre janvier et mars 2026) sont des données **simulées** pour ce test. Les départs sont générés à partir des mêmes signaux que ceux testés : le backtest (le signal « client à risque » repère 8 des 13 départs simulés, précision 19,5 %, lift 2,1) vérifie la mécanique du calcul, il ne prouve pas la capacité prédictive.
- Les **revenus par produit** (prêt personnel 250 000 XOF, carte 40 000, épargne 30 000, activation digitale 15 000) sont des hypothèses : les 11,4 M XOF sont un ordre de grandeur.
- Avec 140 clients, les écarts entre tranches ou entre signaux sont fragiles.

## Données qui amélioreraient l'analyse

Les vrais départs (date et motif), les journaux réels de connexion, la marge par produit, l'historique de consentement marketing, et un identifiant commun entre plaintes et interactions.
