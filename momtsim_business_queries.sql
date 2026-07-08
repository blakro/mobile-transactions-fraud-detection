-- ================================================================
--  MOMTSIM — DÉTECTION DE FRAUDE MOBILE MONEY
--  10 REQUÊTES BUSINESS
--  Table source : transactions (chargée depuis momtsim_cleaned.csv/.parquet)
--  Compatible   : PostgreSQL 12+
--  Chaque requête peut être exécutée indépendamment dans pgAdmin.
-- ================================================================


-- ================================================================
-- QUESTION 1
-- Quel est notre taux de fraude global, et combien représente-t-il
-- en montant ?
-- KPI de pilotage principal du dashboard.
-- ================================================================
SELECT
    COUNT(*)                                                    AS nb_transactions_total,
    COUNT(*) FILTER (WHERE "isFraud" = 1)                       AS nb_transactions_frauduleuses,
    ROUND(100.0 * COUNT(*) FILTER (WHERE "isFraud" = 1) / COUNT(*), 2)      AS taux_fraude_pct,
    ROUND(SUM(amount) FILTER (WHERE "isFraud" = 1))             AS montant_total_fraude,
    ROUND(100.0 * SUM(amount) FILTER (WHERE "isFraud" = 1) / SUM(amount), 2) AS part_montant_fraude_pct
FROM transactions;


-- ================================================================
-- QUESTION 2
-- Sur quels types de transaction la fraude se concentre-t-elle ?
-- Permet de cibler les contrôles automatiques par type plutôt que
-- de tout surveiller au même niveau.
-- ================================================================
SELECT
    "transactionType"                                           AS type_transaction,
    COUNT(*)                                                    AS nb_transactions,
    COUNT(*) FILTER (WHERE "isFraud" = 1)                       AS nb_fraudes,
    ROUND(100.0 * COUNT(*) FILTER (WHERE "isFraud" = 1) / COUNT(*), 2) AS taux_fraude_pct
FROM transactions
GROUP BY "transactionType"
ORDER BY taux_fraude_pct DESC;


-- ================================================================
-- QUESTION 3
-- Quelle est la signature "vidage de compte" et à quelle fréquence
-- apparaît-elle dans les fraudes ?
-- Règle métier directement transformable en alerte temps réel.
-- ================================================================
SELECT
    COUNT(*) FILTER (WHERE "isFraud" = 1)                                              AS nb_fraudes,
    COUNT(*) FILTER (WHERE "isFraud" = 1 AND "newBalInitiator" = 0)                     AS nb_comptes_vides,
    ROUND(
        100.0
        * COUNT(*) FILTER (WHERE "isFraud" = 1 AND "newBalInitiator" = 0)
        / NULLIF(COUNT(*) FILTER (WHERE "isFraud" = 1), 0),
    1) AS pct_comptes_vides
FROM transactions;


-- ================================================================
-- QUESTION 4
-- La fraude cible-t-elle des comptes clients ou des agents/marchands ?
-- Oriente la stratégie de surveillance (réseau d'agents vs pair-à-pair).
-- ================================================================
SELECT
    recipient_type,
    COUNT(*)                                                    AS nb_transactions,
    COUNT(*) FILTER (WHERE "isFraud" = 1)                       AS nb_fraudes,
    ROUND(100.0 * COUNT(*) FILTER (WHERE "isFraud" = 1) / COUNT(*), 2) AS taux_fraude_pct
FROM transactions
GROUP BY recipient_type
ORDER BY taux_fraude_pct DESC;


-- ================================================================
-- QUESTION 5
-- Comment le volume de transactions et le taux de fraude
-- évoluent-ils dans le temps (par step) ?
-- Base de la chronologie affichée dans le dashboard Tableau.
-- ================================================================
SELECT
    step,
    COUNT(*)                                                    AS nb_transactions,
    COUNT(*) FILTER (WHERE "isFraud" = 1)                       AS nb_fraudes,
    ROUND(100.0 * COUNT(*) FILTER (WHERE "isFraud" = 1) / COUNT(*), 2) AS taux_fraude_pct,
    ROUND(SUM(amount))                                          AS montant_total
FROM transactions
GROUP BY step
ORDER BY step;


-- ================================================================
-- QUESTION 6
-- Quelle est la distribution des montants, frauduleux vs légitimes ?
-- Vérifie si un simple seuil sur le montant suffirait à détecter la fraude
-- (réponse attendue : non, la médiane frauduleuse est plus basse).
-- ================================================================
SELECT
    "isFraud",
    COUNT(*)                                                    AS nb_transactions,
    ROUND(AVG(amount))                                          AS montant_moyen,
    ROUND(MIN(amount))                                          AS montant_min,
    ROUND(MAX(amount))                                          AS montant_max,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY amount))  AS montant_median
FROM transactions
GROUP BY "isFraud";


-- ================================================================
-- QUESTION 7
-- Quels sont les 20 initiateurs ayant généré le plus de transactions
-- frauduleuses (en montant) ?
-- Liste prioritaire pour une revue manuelle / blocage de compte.
-- ================================================================
SELECT
    initiator,
    COUNT(*)                                                    AS nb_transactions_frauduleuses,
    ROUND(SUM(amount))                                          AS montant_total_fraude
FROM transactions
WHERE "isFraud" = 1
GROUP BY initiator
ORDER BY montant_total_fraude DESC
LIMIT 20;


-- ================================================================
-- QUESTION 8
-- Quelles transactions présentent une incohérence comptable
-- (solde initial - montant ≠ nouveau solde) côté initiateur ?
-- Contrôle qualité à surveiller en continu sur les nouvelles données.
-- ================================================================
SELECT
    recipient_type,
    COUNT(*)                                                                        AS nb_transactions,
    COUNT(*) FILTER (
        WHERE ABS("oldBalInitiator" - amount - "newBalInitiator") > 0.01
    )                                                                                AS nb_incoherentes,
    ROUND(
        100.0
        * COUNT(*) FILTER (WHERE ABS("oldBalInitiator" - amount - "newBalInitiator") > 0.01)
        / COUNT(*),
    1) AS pct_incoherentes
FROM transactions
GROUP BY recipient_type
ORDER BY pct_incoherentes DESC;


-- ================================================================
-- QUESTION 9
-- Quelles sont les 15 transactions frauduleuses au montant le plus élevé ?
-- Cas à examiner en priorité par l'équipe anti-fraude.
-- ================================================================
SELECT
    step,
    "transactionType"       AS type_transaction,
    initiator,
    recipient,
    amount,
    "oldBalInitiator"       AS solde_initial_initiateur,
    "newBalInitiator"       AS nouveau_solde_initiateur
FROM transactions
WHERE "isFraud" = 1
ORDER BY amount DESC
LIMIT 15;


-- ================================================================
-- QUESTION 10
-- Quels comptes reçoivent des transferts frauduleux de plusieurs
-- initiateurs différents ?
-- Signal fort de compte "mule" utilisé pour blanchir des fonds.
-- ================================================================
SELECT
    recipient,
    COUNT(*)                                                    AS nb_transferts_recus_frauduleux,
    COUNT(DISTINCT initiator)                                   AS nb_initiateurs_distincts,
    ROUND(SUM(amount))                                          AS montant_total_recu
FROM transactions
WHERE "isFraud" = 1
  AND recipient_type = 'client'
GROUP BY recipient
HAVING COUNT(DISTINCT initiator) > 1
ORDER BY nb_initiateurs_distincts DESC, montant_total_recu DESC
LIMIT 20;
