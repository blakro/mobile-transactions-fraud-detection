# Mobile Transactions Fraud Detection (MoMTSim)

![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)
![Python](https://img.shields.io/badge/Python-3.12%2B-blue.svg)
[![Vérification](https://github.com/blakro/mobile-transactions-fraud-detection/actions/workflows/verification.yml/badge.svg)](https://github.com/blakro/mobile-transactions-fraud-detection/actions/workflows/verification.yml)

Pipeline complet **dataset → notebook Python → SQL → Tableau** sur un jeu de données simulé de transactions mobile money (MoMTSim), orienté détection de fraude.

```
CSV brut (4,2 M lignes)
   │  nettoyage + analyse
   ▼
Notebook Python  ──►  Requêtes SQL (PostgreSQL)  ──►  Dashboard Tableau
```

## Contenu du dépôt

| Fichier | Description |
|---|---|
| `momtsim_fraud_analysis.ipynb` | Notebook de nettoyage et d'analyse exploratoire (gestion des nulls, types, doublons, outliers IQR, tendances de fraude). |
| `momtsim_business_queries.sql` | 10 requêtes métier PostgreSQL (taux de fraude, valeur de la règle « compte vidé », fraude par tranche de montant, comptes les plus sollicités…). |
| `momtsim_sample.csv` | Échantillon stratifié de 30 000 lignes (2,5 Mo), représentatif du jeu complet — permet d'exécuter le notebook sans télécharger le fichier brut. |
| `momtsim_dashboard.html` | Dashboard interactif (Chart.js) — KPI, graphiques et table des comptes les plus sollicités. Ouvrir dans un navigateur, avec une connexion internet. |
| `TABLEAU_GUIDE.md` | Guide de construction du dashboard Tableau, feuille par feuille. |
| `tableau/MoMTSim.twb` | Workbook Tableau du dashboard (fichier source, sans données incorporées — se connecte aux extraits `tableau/*.csv`). |
| `tableau/*.csv` | Extraits agrégés (quelques Ko) calculés sur le dataset complet, prêts à connecter dans Tableau. |

## Dashboard

Un **dashboard interactif** est fourni dans [`momtsim_dashboard.html`](momtsim_dashboard.html) : il suffit de l'ouvrir dans un navigateur (aucune installation requise). Il présente les KPI de fraude, la répartition par type de transaction et par destinataire, la chronologie volume/taux de fraude, la distribution des montants et la table des comptes les plus sollicités. Il sert aussi de **maquette de référence** pour reconstruire le dashboard équivalent dans Tableau en suivant [`TABLEAU_GUIDE.md`](TABLEAU_GUIDE.md).

Le dashboard Tableau correspondant est disponible dans [`tableau/MoMTSim.twb`](tableau/MoMTSim.twb) — à ouvrir avec Tableau Desktop ou Tableau Public. Il cherche les extraits `tableau/*.csv` dans son propre dossier ; si Tableau demande où ils se trouvent, indiquez-lui ce dossier.

## Données

### Où trouver le jeu de données complet

Le dataset complet est publié en accès libre sur Mendeley Data :

> **Synthetic Mobile Money Transaction Dataset**
> Denish Azamuke — Publié le 29 octobre 2024, Version 2
> DOI : [10.17632/zhj366m53p.2](https://doi.org/10.17632/zhj366m53p.2)
> Lien : <https://data.mendeley.com/datasets/zhj366m53p/2>

Ce jeu de données rassemble des enregistrements **synthétiques** de transactions mobile money, générés pour ressembler fidèlement à des données réelles en vue de l'entraînement de modèles de machine learning pour la détection de fraude financière. Il a été produit avec la plateforme **MoMTSim**, une simulation multi-agents conçue pour reproduire l'écosystème financier du mobile money. Les paramètres de la simulation s'appuient sur des données financières réelles afin de garantir le réalisme de la dynamique des transactions. La fidélité du jeu de données aux données réelles a été validée par plusieurs méthodes statistiques (somme des erreurs quadratiques, test de Kolmogorov-Smirnov, graphiques de Bland-Altman), confirmant son exactitude et son utilité pour la recherche comme pour les applications pratiques de détection de transactions frauduleuses.

### Fichiers de données locaux

Le fichier brut `MoMTSim_20240722202413_1000_dataset.csv` (~4,2 M lignes, ~360 Mo) **n'est pas versionné** : il dépasse la limite de 100 Mo de GitHub. Il en va de même pour les fichiers nettoyés générés par le notebook (`momtsim_cleaned.csv` / `.parquet`). Téléchargez-le depuis Mendeley (lien ci-dessus) et placez-le à la racine du dépôt pour l'utiliser à la place de l'échantillon.

Le notebook détecte automatiquement la source :
- si le fichier complet est présent à la racine du dépôt (ou dans le dossier juste au-dessus), il l'utilise ;
- sinon, il bascule sur `momtsim_sample.csv` versionné ici.

### Schéma des colonnes

| Colonne | Type | Description |
|---|---|---|
| `step` | int | Unité de temps de la simulation (1 step ≈ 1 heure) |
| `transactionType` | catégorie | PAYMENT, TRANSFER, DEPOSIT, WITHDRAWAL, DEBIT |
| `amount` | float | Montant de la transaction |
| `initiator` | string | Identifiant du compte émetteur (client) |
| `oldBalInitiator` / `newBalInitiator` | float | Solde émetteur avant / après |
| `recipient` | string | Identifiant du destinataire (client ou agent/marchand) |
| `oldBalRecipient` / `newBalRecipient` | float | Solde destinataire avant / après |
| `isFraud` | int | 1 = transaction frauduleuse, 0 = légitime |

## Principaux constats

- **Taux de fraude global : 52,8 %** — anormalement élevé, signe d'un jeu de données **rééquilibré artificiellement** pour l'entraînement de modèles (ne pas interpréter comme un taux réel en production).
- **La fraude est confinée à 100 % aux transactions `TRANSFER`** (~89 % des transferts sont frauduleux) ; les autres types n'en comptent aucune.
- **~74 % des fraudes vident intégralement le compte** de l'émetteur (montant = solde disponible, nouveau solde = 0). Dans l'échantillon, aucun transfert honnête ne le fait : la règle « transfert qui vide le compte » attrape trois fraudes sur quatre sans fausse alerte.
- **Les montants frauduleux ont deux pics** : la moitié des fraudes portent sur moins de 100, 46 % sur 10 000 à 1 million. Entre 100 et 1 000, presque tout est légitime.
- La fraude ne cible **jamais** un agent/marchand, uniquement des comptes clients.
- **Aucun compte « mule » ne se détache.** Les 50 comptes les plus sollicités reçoivent 184 à 187 transferts frauduleux, mais un compte en reçoit déjà une centaine en moyenne.

### Ce qu'il ne faut pas en conclure

Ces données sont **simulées**, et la fraude y est trop facile à reconnaître : dans l'échantillon, *tous* les transferts inférieurs à 10 000 sont frauduleux. Aucun service réel ne se comporte ainsi. Le projet montre donc une méthode, du fichier brut au tableau de bord. Ses règles ne sont pas à reprendre telles quelles : il faudrait d'abord mesurer, sur de vraies transactions, combien de clients honnêtes elles dérangeraient.

## Reproduire l'analyse

```bash
pip install -r requirements.txt
jupyter notebook momtsim_fraud_analysis.ipynb
```

Les résultats enregistrés dans le notebook viennent du fichier complet. Relancé sur l'échantillon, il donne les mêmes taux à quelques dixièmes près ; seules les sommes d'argent changent.

La dernière cellule charge les données dans PostgreSQL. La connexion se règle avec les variables d'environnement habituelles (`PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD`, `PGDATABASE`), jamais dans le notebook. Les requêtes s'exécutent ensuite avec :

```bash
psql -f momtsim_business_queries.sql
```

À chaque modification, GitHub Actions rejoue le notebook sur l'échantillon, puis les 10 requêtes sur une vraie base PostgreSQL.

## Licence

Distribué sous licence MIT — voir [`LICENSE`](LICENSE).
