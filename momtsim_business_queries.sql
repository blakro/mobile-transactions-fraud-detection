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
    -- conversion en numeric : PostgreSQL ne sait arrondir à 2 décimales que ce type
    ROUND((100.0 * SUM(amount) FILTER (WHERE "isFraud" = 1) / SUM(amount))::numeric, 2) AS part_montant_fraude_pct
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
-- Que vaut la règle « un transfert qui vide le compte est une alerte » ?
-- Deux questions à poser à toute règle avant de l'automatiser :
--   part des fraudes repérées : combien de fraudes attrape-t-elle ?
--   part d'alertes justifiées : combien de clients honnêtes dérange-t-elle ?
-- ================================================================
SELECT
    COUNT(*) FILTER (WHERE "isFraud" = 1)                                               AS nb_fraudes,
    COUNT(*) FILTER (WHERE "newBalInitiator" = 0)                                       AS nb_alertes,
    COUNT(*) FILTER (WHERE "isFraud" = 1 AND "newBalInitiator" = 0)                     AS nb_alertes_justifiees,
    ROUND(
        100.0
        * COUNT(*) FILTER (WHERE "isFraud" = 1 AND "newBalInitiator" = 0)
        / NULLIF(COUNT(*) FILTER (WHERE "isFraud" = 1), 0),
    1) AS pct_fraudes_reperees,
    ROUND(
        100.0
        * COUNT(*) FILTER (WHERE "isFraud" = 1 AND "newBalInitiator" = 0)
        / NULLIF(COUNT(*) FILTER (WHERE "newBalInitiator" = 0), 0),
    1) AS pct_alertes_justifiees
FROM transactions
WHERE "transactionType" = 'TRANSFER';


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
-- Le montant d'un transfert suffit-il à repérer la fraude ?
-- Regarder par tranche, et pas seulement la médiane : la fraude a deux
-- pics, l'un sous 100, l'autre entre 10 000 et 1 000 000.
-- Dans l'échantillon, aucun transfert honnête ne descend sous 10 000 :
-- un simple seuil y attrape donc une bonne moitié des fraudes. C'est un
-- effet du simulateur, à ne pas transposer à un service réel.
-- ================================================================
SELECT
    CASE
        WHEN amount < 100     THEN '1. moins de 100'
        WHEN amount < 10000   THEN '2. de 100 à 10 000'
        WHEN amount < 100000  THEN '3. de 10 000 à 100 000'
        WHEN amount < 1000000 THEN '4. de 100 000 à 1 000 000'
        ELSE                       '5. 1 000 000 et plus'
    END                                                         AS tranche_montant,
    COUNT(*)                                                    AS nb_transferts,
    COUNT(*) FILTER (WHERE "isFraud" = 1)                       AS nb_fraudes,
    ROUND(100.0 * COUNT(*) FILTER (WHERE "isFraud" = 1) / COUNT(*), 2) AS taux_fraude_pct
FROM transactions
WHERE "transactionType" = 'TRANSFER'
GROUP BY tranche_montant
ORDER BY tranche_montant;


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
-- Quels comptes reçoivent le plus de transferts frauduleux, et se
-- détachent-ils vraiment des autres ?
-- Un compte « mule », qui sert à blanchir des fonds, reçoit de l'argent
-- de beaucoup d'émetteurs. Mais ici presque tous les comptes clients sont
-- dans ce cas : seul l'écart à la moyenne a un sens.
-- ================================================================
SELECT
    recipient,
    COUNT(*)                                                    AS nb_transferts_recus_frauduleux,
    COUNT(DISTINCT initiator)                                   AS nb_initiateurs_distincts,
    ROUND(SUM(amount))                                          AS montant_total_recu,
    ROUND(AVG(COUNT(*)) OVER (), 1)                             AS moyenne_par_compte,
    ROUND(COUNT(*) / AVG(COUNT(*)) OVER (), 1)                  AS fois_la_moyenne
FROM transactions
WHERE "isFraud" = 1
  AND recipient_type = 'client'
GROUP BY recipient
ORDER BY nb_initiateurs_distincts DESC, montant_total_recu DESC
LIMIT 20;
