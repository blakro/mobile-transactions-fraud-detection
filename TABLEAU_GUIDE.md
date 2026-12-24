# Guide de construction du dashboard Tableau — Détection de Fraude MoMTSim

Ce guide décrit, feuille par feuille, comment reconstruire le tableau de bord dans **Tableau Public / Desktop** à partir des extraits agrégés du dossier `tableau/`. Ces extraits sont calculés sur le jeu de données **complet** (4,2 M lignes) : les chiffres affichés portent donc sur toutes les transactions simulées, et pas sur l'échantillon, tout en gardant un dépôt léger et un dashboard rapide.

## Sources de données (dossier `tableau/`)

| Fichier | Grain | Usage |
|---|---|---|
| `kpi_summary.csv` | 1 ligne | Cartes KPI (taux de fraude, montant, volumes) |
| `agg_by_type.csv` | 1 ligne / type de transaction | Barres : fraude par type |
| `agg_by_step.csv` | 1 ligne / step | Chronologie volume + taux de fraude |
| `agg_by_recipient_type.csv` | 1 ligne / type de destinataire | Fraude client vs agent/marchand |
| `agg_amount_distribution.csv` | 1 ligne / tranche × statut | Histogramme des montants |
| `top_mule_accounts.csv` | ≤ 50 lignes | Table des comptes qui reçoivent le plus de transferts frauduleux |

> Connecter chaque CSV comme une source de données distincte (**Data → New Data Source → Text file**). Aucune jointure n'est nécessaire : chaque feuille utilise une seule source.

## Palette de couleurs (cohérente avec le notebook)

| Rôle | Couleur | Hex |
|---|---|---|
| Fraude / alerte | Rouge | `#E4572E` |
| Neutre / légitime | Gris | `#8C8C8C` |
| Accent secondaire | Bleu | `#2C6E9B` |
| Texte / fonds sombres | Anthracite | `#1A1A1A` |

---

## Feuille 1 — Cartes KPI (`kpi_summary.csv`)

Quatre indicateurs en haut du dashboard. Pour chacun : glisser la mesure sur **Text**, mettre en forme en grand, masquer les axes.

| Carte | Champ | Format | Valeur attendue |
|---|---|---|---|
| Taux de fraude global | `taux_fraude_pct` | 52,84 % | **52,8 %** |
| Transactions frauduleuses | `nb_fraudes` | nombre | **2 233 118** |
| Montant frauduleux | `montant_fraude` | monétaire | **~74,5 Md** |
| Part du montant frauduleux | `part_montant_fraude_pct` | 33,24 % | **33,2 %** |

*Astuce :* créer une feuille par carte (une seule mesure en Text, titre descriptif), puis les empiler dans le dashboard. Colorer le fond du taux de fraude en rouge `#E4572E`.

## Feuille 2 — Fraude par type de transaction (`agg_by_type.csv`)

- **Colonnes :** `transactionType` (trier par `nb_transactions` décroissant)
- **Lignes :** `taux_fraude_pct`
- **Marks :** Bar. **Color :** `taux_fraude_pct` (ou règle : rouge si > 0, gris sinon).
- **Label :** `taux_fraude_pct` + `nb_transactions` en info-bulle.
- **Titre :** « La fraude est confinée aux TRANSFER (~89 %) »
- **Résultat attendu :** seule `TRANSFER` a une barre (~88,9 %) ; les 4 autres types sont à 0 %.

## Feuille 3 — Chronologie volume & taux de fraude (`agg_by_step.csv`)

Graphique à double axe :
- **Colonnes :** `step` (continu)
- **Lignes :** `nb_transactions` (axe 1, ligne grise `#8C8C8C`) **et** `taux_fraude_pct` (axe 2, ligne rouge `#E4572E`)
- Clic droit sur le 2ᵉ axe → **Dual Axis**, puis **Synchronize Axis** décoché (échelles différentes).
- **Titre :** « Volume de transactions et taux de fraude dans le temps »

## Feuille 4 — Fraude par type de destinataire (`agg_by_recipient_type.csv`)

- **Colonnes :** `recipient_type`
- **Lignes :** `taux_fraude_pct`
- **Marks :** Bar, couleur rouge/gris.
- **Titre :** « La fraude ne cible jamais un agent/marchand »
- **Résultat attendu :** `client` ≈ 88,9 %, `agent_marchand` = 0 %.

## Feuille 5 — Distribution des montants (`agg_amount_distribution.csv`)

Histogramme empilé légitime vs fraude :
- **Colonnes :** `tranche_montant` (trier par `log_amount_bin`)
- **Lignes :** `nb_transactions`
- **Color :** `statut` → Fraude = `#E4572E`, Legitime = `#8C8C8C`.
- **Titre :** « La fraude a deux pics : moins de 100, puis de 10 000 à 1 million »
- **À lire :** la moitié des fraudes portent sur moins de 100, 46 % sur 10 000 à 1 million. Sous 100, la quasi-totalité des transactions sont frauduleuses : c'est un effet du simulateur.

## Feuille 6 — Comptes les plus sollicités (`top_mule_accounts.csv`)

Table de détail (l'onglet du classeur s'appelle encore « Comptes « mules » à risque ») :
- **Lignes :** `recipient`
- **Mesures (Text) :** `nb_emetteurs_distincts`, `nb_transferts_recus`, `montant_total_recu`
- Trier par `nb_emetteurs_distincts` décroissant.
- Colorer `montant_total_recu` en dégradé (Marks → Color).
- **Titre :** « Comptes qui reçoivent le plus de transferts frauduleux (une centaine en moyenne par compte) »
- **À lire :** un compte « mule » sert à blanchir des fonds et reçoit de l'argent de beaucoup d'émetteurs. Ici, aucun compte ne se détache : 184 à 187 transferts pour les 50 premiers, une centaine en moyenne pour les autres. Sur des données réelles, c'est l'écart à cette moyenne qu'il faudrait surveiller.

---

## Assemblage du dashboard

1. **Nouveau Dashboard**, taille fixe *Desktop (1200 × 900)* ou *Automatic*.
2. Bandeau supérieur : les 4 cartes KPI (Feuille 1) côte à côte, fond anthracite `#1A1A1A`, texte blanc.
3. Ligne centrale : Feuille 2 (fraude par type) à gauche, Feuille 4 (par destinataire) à droite.
4. Feuille 3 (chronologie) en pleine largeur sous les KPI.
5. Bas : Feuille 5 (distribution) à gauche, Feuille 6 (comptes les plus sollicités) à droite.
6. Ajouter un **titre** : « MoMTSim — Détection de Fraude Mobile Money » et une note de bas de page :
   *« Jeu de données simulé, rééquilibré (52,8 % de fraude) — non représentatif d'un taux réel en production. »*
7. Facultatif : ajouter `transactionType` comme **filtre** appliqué à plusieurs feuilles (Dashboard → Use as Filter).

## Export pour le portfolio

- **Tableau Public** : *Server → Tableau Public → Save to Tableau Public As…* → l'URL publique peut être ajoutée au README.
- Sauvegarder aussi le `.twbx` (classeur empaqueté, données incluses) dans ce dossier pour que le dashboard reste ouvrable sans les CSV.

> Une fois le `.twbx` créé, vérifier qu'il reste sous 100 Mo (il le sera : les extraits agrégés pèsent quelques Ko) avant de le committer.
