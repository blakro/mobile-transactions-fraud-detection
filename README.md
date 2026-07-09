# Mobile Transactions Fraud Detection (MoMTSim)

![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)
![Python](https://img.shields.io/badge/Python-3.9-blue.svg)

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
| `momtsim_business_queries.sql` | 10 requêtes métier PostgreSQL (taux de fraude, signature « vidage de compte », comptes mules, top fraudeurs…). |
| `momtsim_sample.csv` | Échantillon stratifié de 30 000 lignes (2,5 Mo), représentatif du jeu complet — permet d'exécuter le notebook sans télécharger le fichier brut. |
| `momtsim_dashboard.html` | Dashboard interactif autonome (Chart.js) — KPI, graphiques et table des comptes à risque. Ouvrir dans un navigateur. |
| `TABLEAU_GUIDE.md` | Guide de construction du dashboard Tableau, feuille par feuille. |
| `tableau/MoMTSim.twb` | Workbook Tableau du dashboard (fichier source, sans données incorporées — se connecte aux extraits `tableau/*.csv`). |
| `tableau/*.csv` | Extraits agrégés (quelques Ko) calculés sur le dataset complet, prêts à connecter dans Tableau. |

## Dashboard

Un **dashboard interactif** est fourni dans [`momtsim_dashboard.html`](momtsim_dashboard.html) : il suffit de l'ouvrir dans un navigateur (aucune installation requise). Il présente les KPI de fraude, la répartition par type de transaction et par destinataire, la chronologie volume/taux de fraude, la distribution des montants et la table des comptes « mules ». Il sert aussi de **maquette de référence** pour reconstruire le dashboard équivalent dans Tableau en suivant [`TABLEAU_GUIDE.md`](TABLEAU_GUIDE.md).

Le dashboard Tableau correspondant est disponible dans [`tableau/MoMTSim.twb`](tableau/MoMTSim.twb) — à ouvrir avec Tableau Desktop ou Tableau Public (les extraits `tableau/*.csv` doivent rester dans le même dossier).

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
- si le fichier complet est présent à la racine du dépôt, il l'utilise ;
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
- **~74 % des fraudes vident intégralement le compte** de l'émetteur (montant = solde disponible, nouveau solde = 0) — signature exploitable comme règle d'alerte.
- La fraude ne cible **jamais** un agent/marchand, uniquement des comptes clients.

## Reproduire l'analyse

```bash
pip install pandas numpy matplotlib pyarrow sqlalchemy psycopg2-binary
jupyter notebook momtsim_fraud_analysis.ipynb
```

L'export vers PostgreSQL et les requêtes SQL supposent une base locale ; adapter les identifiants de connexion en fin de notebook.

## Licence

Distribué sous licence MIT — voir [`LICENSE`](LICENSE).
