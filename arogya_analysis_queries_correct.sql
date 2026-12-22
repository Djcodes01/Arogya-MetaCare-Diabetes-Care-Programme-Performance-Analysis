-- Arogya MetaCare - Beginner-friendly SQL analysis queries
-- 32 queries | SQLite-compatible version
-- The calculations, filters, joins, grouping and sorting are kept the same
-- so the query results remain unchanged.

-- Q01. Programme headline KPIs
-- How many patients are enrolled, and what is the programme profile?
SELECT
    COUNT(*) AS patients,
    SUM(has_app) AS app_users,
    ROUND(100.0 * SUM(has_app) / COUNT(*), 1) AS pct_app_users,
    ROUND(AVG(age), 1) AS avg_age,
    ROUND(100.0 * SUM(CASE WHEN diagnosis_status_recorded = 'Diabetes range' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_diabetes_recorded,
    ROUND(100.0 * SUM(CASE WHEN central_obesity = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_central_obesity,
    ROUND(100.0 * SUM(CASE WHEN bp_category LIKE 'Stage%' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_hypertension_baseline
FROM dim_patient;


-- Q02. Enrolment by year
-- How many patients joined each year?
SELECT
    enrolment_year,
    COUNT(*) AS enrolled,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_total
FROM dim_patient
GROUP BY enrolment_year
ORDER BY enrolment_year;


-- Q03. Patient population by city
-- Compare patient count, age, insurance, app use and baseline HbA1c by city.
SELECT
    city,
    region,
    COUNT(*) AS patients,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_programme,
    ROUND(AVG(age), 1) AS avg_age,
    ROUND(100.0 * AVG(CASE WHEN has_health_insurance = 'Yes' THEN 1.0 ELSE 0 END), 1) AS pct_insured,
    ROUND(100.0 * AVG(has_app), 1) AS pct_app_users,
    ROUND(AVG(hba1c_level), 2) AS avg_baseline_hba1c
FROM dim_patient
GROUP BY city, region
ORDER BY patients DESC;


-- Q04. Patient profile by age group and gender
SELECT
    age_group,
    gender,
    COUNT(*) AS patients,
    ROUND(AVG(hba1c_level), 2) AS avg_hba1c,
    ROUND(AVG(bmi), 1) AS avg_bmi,
    ROUND(100.0 * AVG(CASE WHEN physical_activity_level = 'Sedentary' THEN 1.0 ELSE 0 END), 1) AS pct_sedentary
FROM dim_patient
GROUP BY age_group, gender
ORDER BY age_group, gender;


-- Q05. Risk tier compared with baseline health status
-- This query helps check whether the risk-tier label matches the recorded health profile.
SELECT
    programme_risk_tier,
    diagnosis_status_recorded,
    glycemic_status_by_hba1c,
    COUNT(*) AS patients,
    ROUND(AVG(hba1c_level), 2) AS avg_hba1c
FROM dim_patient
GROUP BY programme_risk_tier, diagnosis_status_recorded, glycemic_status_by_hba1c
ORDER BY programme_risk_tier, patients DESC;


-- Q06. First visit compared with last visit
-- Use patients who have at least two visits.
-- ROW_NUMBER marks the first and last visit for each patient.
WITH ranked AS (
    SELECT
        patient_id,
        visit_number,
        hba1c_level,
        blood_pressure_systolic AS sbp,
        weight_kg,
        ROW_NUMBER() OVER (PARTITION BY patient_id ORDER BY visit_number ASC) AS rn_first,
        ROW_NUMBER() OVER (PARTITION BY patient_id ORDER BY visit_number DESC) AS rn_last
    FROM fact_visits
),
patient_first_last AS (
    SELECT
        first_visit.patient_id,
        first_visit.hba1c_level AS a1c_first,
        last_visit.hba1c_level AS a1c_last,
        first_visit.sbp AS sbp_first,
        last_visit.sbp AS sbp_last,
        first_visit.weight_kg AS wt_first,
        last_visit.weight_kg AS wt_last
    FROM ranked AS first_visit
    JOIN ranked AS last_visit
        ON first_visit.patient_id = last_visit.patient_id
       AND first_visit.rn_first = 1
       AND last_visit.rn_last = 1
    WHERE first_visit.patient_id IN (
        SELECT patient_id
        FROM fact_visits
        GROUP BY patient_id
        HAVING COUNT(*) >= 2
    )
)
SELECT
    COUNT(*) AS patients_with_followup,
    ROUND(AVG(a1c_first), 2) AS hba1c_first,
    ROUND(AVG(a1c_last), 2) AS hba1c_last,
    ROUND(AVG(a1c_last - a1c_first), 2) AS avg_change,
    ROUND(100.0 * AVG(CASE WHEN a1c_last - a1c_first <= -0.5 THEN 1.0 ELSE 0 END), 1) AS pct_improved_0_5,
    ROUND(100.0 * AVG(CASE WHEN a1c_first < 7 THEN 1.0 ELSE 0 END), 1) AS pct_at_target_first,
    ROUND(100.0 * AVG(CASE WHEN a1c_last < 7 THEN 1.0 ELSE 0 END), 1) AS pct_at_target_last,
    ROUND(AVG(sbp_last - sbp_first), 1) AS avg_sbp_change,
    ROUND(AVG(wt_last - wt_first), 2) AS avg_weight_change_kg
FROM patient_first_last;


-- Q07. HbA1c improvement by starting HbA1c group
SELECT
    p.hba1c_band_baseline AS baseline_band,
    COUNT(*) AS patients,
    ROUND(AVG(s.hba1c_first), 2) AS first_a1c,
    ROUND(AVG(s.hba1c_last), 2) AS last_a1c,
    ROUND(AVG(s.hba1c_delta), 2) AS avg_change,
    ROUND(100.0 * AVG(s.improved_hba1c_gt0_5), 1) AS pct_improved_0_5,
    ROUND(100.0 * AVG(s.reached_target_last), 1) AS pct_at_target_last
FROM patient_summary AS s
JOIN dim_patient AS p
    USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.hba1c_band_baseline
ORDER BY MIN(s.hba1c_first);


-- Q08. HbA1c and fasting sugar across visits
-- Include patients who have at least four visits, and show visits 1 to 4.
SELECT
    visit_number,
    COUNT(*) AS patients,
    ROUND(AVG(hba1c_level), 2) AS avg_hba1c,
    ROUND(AVG(fasting_blood_sugar), 0) AS avg_fbs,
    ROUND(100.0 * AVG(hba1c_at_target), 1) AS pct_at_target
FROM fact_visits
WHERE patient_id IN (
    SELECT patient_id
    FROM patient_summary
    WHERE n_visits >= 4
)
AND visit_number <= 4
GROUP BY visit_number
ORDER BY visit_number;


-- Q09. Outcomes across different patient groups
-- UNION ALL combines the results for each type of patient group.
SELECT
    'Age group' AS dimension,
    p.age_group AS segment,
    COUNT(*) AS n,
    ROUND(AVG(s.hba1c_first), 2) AS base_a1c,
    ROUND(AVG(s.hba1c_delta), 2) AS avg_change,
    ROUND(100.0 * AVG(s.reached_target_last), 1) AS pct_target_last
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.age_group

UNION ALL

SELECT
    'Risk tier',
    p.programme_risk_tier,
    COUNT(*),
    ROUND(AVG(s.hba1c_first), 2),
    ROUND(AVG(s.hba1c_delta), 2),
    ROUND(100.0 * AVG(s.reached_target_last), 1)
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.programme_risk_tier

UNION ALL

SELECT
    'Physical activity',
    p.physical_activity_level,
    COUNT(*),
    ROUND(AVG(s.hba1c_first), 2),
    ROUND(AVG(s.hba1c_delta), 2),
    ROUND(100.0 * AVG(s.reached_target_last), 1)
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.physical_activity_level

UNION ALL

SELECT
    'BMI category',
    p.bmi_category,
    COUNT(*),
    ROUND(AVG(s.hba1c_first), 2),
    ROUND(AVG(s.hba1c_delta), 2),
    ROUND(100.0 * AVG(s.reached_target_last), 1)
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.bmi_category

UNION ALL

SELECT
    'Gender',
    p.gender,
    COUNT(*),
    ROUND(AVG(s.hba1c_first), 2),
    ROUND(AVG(s.hba1c_delta), 2),
    ROUND(100.0 * AVG(s.reached_target_last), 1)
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.gender

UNION ALL

SELECT
    'Enrolment year',
    CAST(p.enrolment_year AS TEXT),
    COUNT(*),
    ROUND(AVG(s.hba1c_first), 2),
    ROUND(AVG(s.hba1c_delta), 2),
    ROUND(100.0 * AVG(s.reached_target_last), 1)
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
WHERE s.has_followup = 1
GROUP BY p.enrolment_year;


-- Q10. Blood pressure control by starting BP category
SELECT
    p.bp_category AS baseline_bp_category,
    COUNT(*) AS patients,
    ROUND(100.0 * AVG(CASE WHEN s.bp_drugs = 0 THEN 1.0 ELSE 0 END), 1) AS pct_no_bp_drug_ever,
    ROUND(AVG(s.sbp_first), 1) AS sbp_first,
    ROUND(AVG(s.sbp_last), 1) AS sbp_last,
    ROUND(100.0 * AVG(s.bp_controlled_last), 1) AS pct_controlled_last_140_90
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
GROUP BY p.bp_category
ORDER BY MIN(s.sbp_first);


-- Q11. BP, HbA1c and weight by visit number
SELECT
    visit_number,
    COUNT(*) AS visits,
    ROUND(100.0 * AVG(hba1c_at_target), 1) AS pct_hba1c_lt7,
    ROUND(100.0 * AVG(bp_controlled_140_90), 1) AS pct_bp_lt140_90,
    ROUND(100.0 * AVG(bp_controlled_130_80), 1) AS pct_bp_lt130_80,
    ROUND(AVG(weight_change_from_baseline), 2) AS avg_weight_change
FROM fact_visits
GROUP BY visit_number
ORDER BY visit_number;


-- Q12. Number of visits and patients who became inactive
SELECT
    n_visits,
    COUNT(*) AS patients,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_patients,
    ROUND(AVG(hba1c_first), 2) AS avg_baseline_hba1c,
    ROUND(100.0 * AVG(flag_lapsed_gt200d), 1) AS pct_lapsed_gt200d
FROM patient_summary
GROUP BY n_visits
ORDER BY n_visits;


-- Q13. Patient retention by programme risk tier
SELECT
    p.programme_risk_tier AS tier,
    COUNT(*) AS patients,
    ROUND(100.0 * AVG(s.flag_single_visit_only), 1) AS pct_single_visit,
    ROUND(AVG(s.n_visits), 2) AS avg_visits
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
GROUP BY p.programme_risk_tier
ORDER BY pct_single_visit DESC;


-- Q14. Planned review date compared with actual return
SELECT
    note_type,
    COUNT(*) AS notes_with_plan_and_next_visit,
    ROUND(AVG(planned_review_days), 0) AS planned_days,
    ROUND(AVG(planned_review_days + review_overdue_days), 0) AS actual_days,
    ROUND(AVG(review_overdue_days), 0) AS avg_days_late,
    ROUND(100.0 * AVG(CASE WHEN review_overdue_days > 14 THEN 1.0 ELSE 0 END), 1) AS pct_more_than_2wks_late
FROM fact_clinical_notes
WHERE review_overdue_days IS NOT NULL
GROUP BY note_type
ORDER BY note_type;


-- Q15. Provider workload by city
-- First count the visits handled by each provider.
WITH provider_visits AS (
    SELECT
        provider_id,
        COUNT(*) AS visits
    FROM fact_visits
    GROUP BY provider_id
)
SELECT
    d.city,
    COUNT(*) AS providers,
    SUM(provider_visits.visits) AS visits,
    ROUND(1.0 * SUM(provider_visits.visits) / COUNT(*), 0) AS visits_per_provider
FROM provider_visits
JOIN dim_provider AS d USING (provider_id)
GROUP BY d.city
ORDER BY visits_per_provider DESC;


-- Q16. Provider workload by specialty
WITH provider_visits AS (
    SELECT
        provider_id,
        COUNT(*) AS visits
    FROM fact_visits
    GROUP BY provider_id
)
SELECT
    d.specialty,
    COUNT(*) AS providers,
    MIN(provider_visits.visits) AS min_visits,
    ROUND(AVG(provider_visits.visits), 0) AS avg_visits,
    MAX(provider_visits.visits) AS max_visits
FROM provider_visits
JOIN dim_provider AS d USING (provider_id)
GROUP BY d.specialty
ORDER BY avg_visits DESC;


-- Q17. Provider outcomes compared with expected outcomes
-- Group baseline HbA1c into half-point bands before calculating the expected change.
WITH provider_changes AS (
    SELECT
        provider_id,
        hba1c_change_from_baseline AS change_value,
        ROUND(hba1c_baseline * 2) / 2.0 AS baseline_band
    FROM fact_visits
    WHERE visit_number > 1
),
expected_change AS (
    SELECT
        baseline_band,
        AVG(change_value) AS exp_change
    FROM provider_changes
    GROUP BY baseline_band
)
SELECT
    d.provider_id,
    d.provider_label,
    d.years_experience,
    COUNT(*) AS follow_up_visits,
    ROUND(AVG(provider_changes.change_value), 2) AS observed_change,
    ROUND(AVG(provider_changes.change_value - expected_change.exp_change), 3) AS adjusted_vs_expected
FROM provider_changes
JOIN expected_change USING (baseline_band)
JOIN dim_provider AS d USING (provider_id)
GROUP BY d.provider_id, d.provider_label, d.years_experience
HAVING COUNT(*) >= 150
ORDER BY adjusted_vs_expected;


-- Q18. Reasons for medication discontinuation
SELECT
    discontinuation_reason,
    therapy_area,
    COUNT(*) AS discontinued,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_all_stops
FROM fact_medications
WHERE status = 'Discontinued'
GROUP BY discontinuation_reason, therapy_area
ORDER BY discontinued DESC;


-- Q19. Treatment changes when follow-up HbA1c is high
-- EXISTS checks whether a matching medication change is recorded for the visit.
SELECT
    f.hba1c_band,
    COUNT(*) AS follow_up_visits,
    ROUND(
        100.0 * AVG(
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM fact_medications AS m
                    WHERE m.visit_id = f.visit_id
                      AND m.therapy_area = 'Glycaemic'
                      AND m.origin IN ('New at follow-up', 'Intensification')
                )
                THEN 1.0 ELSE 0
            END
        ),
        1
    ) AS pct_with_glycaemic_change
FROM fact_visits AS f
WHERE f.visit_number > 1
GROUP BY f.hba1c_band
ORDER BY MIN(f.hba1c_level);


-- Q20. App engagement by week after enrolment
SELECT
    weeks_since_enrolment AS week_no,
    COUNT(DISTINCT patient_id) AS active_loggers,
    ROUND(
        100.0 * COUNT(DISTINCT patient_id) /
        (SELECT COUNT(DISTINCT patient_id) FROM fact_lifestyle_weekly),
        1
    ) AS pct_of_app_users
FROM fact_lifestyle_weekly
GROUP BY weeks_since_enrolment
ORDER BY weeks_since_enrolment;


-- Q21. App engagement tier compared with HbA1c outcome
SELECT
    engagement_tier,
    COUNT(*) AS patients,
    ROUND(AVG(hba1c_first), 2) AS base_a1c,
    ROUND(AVG(hba1c_delta), 2) AS avg_change,
    ROUND(100.0 * AVG(reached_target_last), 1) AS pct_target_last
FROM patient_summary
WHERE has_followup = 1
GROUP BY engagement_tier
ORDER BY engagement_tier;


-- Q22. Adherence and behaviour compared with outcomes
-- NTILE(4) divides app users into four groups based on average adherence.
WITH adherence_groups AS (
    SELECT
        patient_id,
        avg_adherence,
        avg_sugary_drinks,
        avg_steps,
        hba1c_first,
        hba1c_delta,
        hba1c_last,
        NTILE(4) OVER (ORDER BY avg_adherence) AS adh_q
    FROM patient_summary
    WHERE has_app = 1
      AND has_followup = 1
      AND avg_adherence IS NOT NULL
)
SELECT
    adh_q AS adherence_quartile_1_low_4_high,
    COUNT(*) AS patients,
    ROUND(AVG(avg_adherence), 1) AS avg_adherence_pct,
    ROUND(AVG(hba1c_first), 2) AS base_a1c,
    ROUND(AVG(hba1c_last), 2) AS last_a1c,
    ROUND(AVG(hba1c_delta), 2) AS avg_change,
    ROUND(AVG(avg_sugary_drinks), 1) AS sugary_drinks_per_wk,
    ROUND(AVG(avg_steps), 0) AS avg_steps
FROM adherence_groups
GROUP BY adh_q
ORDER BY adh_q;


-- Q23. Lab-based care gaps
SELECT
    COUNT(*) AS lab_visits,
    COUNT(DISTINCT patient_id) AS patients,
    ROUND(100.0 * AVG(ldl_gt100), 1) AS pct_ldl_gt100,
    ROUND(100.0 * AVG(egfr_lt60), 1) AS pct_egfr_lt60,
    ROUND(100.0 * AVG(acr_albuminuria), 1) AS pct_albuminuria_among_tested,
    ROUND(AVG(triglycerides), 0) AS avg_tg
FROM fact_labs_wide;


-- Q24. Latest lab results and possible treatment gaps
SELECT
    SUM(CASE WHEN last_ldl_cholesterol > 100 THEN 1 ELSE 0 END) AS patients_latest_ldl_gt100,
    SUM(flag_ldl_gt100_no_statin) AS ldl_gt100_and_no_lipid_drug,
    SUM(CASE WHEN last_egfr < 45 THEN 1 ELSE 0 END) AS patients_latest_egfr_lt45,
    SUM(flag_egfr_lt45_on_metformin) AS egfr_lt45_on_active_metformin
FROM patient_summary;


-- Q25. Lab testing coverage by visit type
-- EXISTS checks whether each visit has a matching lab record.
SELECT
    f.visit_type,
    COUNT(*) AS visits,
    ROUND(
        100.0 * AVG(
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM fact_labs_wide AS l
                    WHERE l.visit_id = f.visit_id
                )
                THEN 1.0 ELSE 0
            END
        ),
        1
    ) AS pct_with_labs
FROM fact_visits AS f
GROUP BY f.visit_type
ORDER BY visits DESC;


-- Q26. Themes found in clinical notes
SELECT
    note_type,
    COUNT(*) AS notes,
    ROUND(100.0 * AVG(nlp_bp_above_goal), 1) AS pct_bp_above_goal,
    ROUND(100.0 * AVG(nlp_hba1c_above_target), 1) AS pct_hba1c_above_target,
    ROUND(100.0 * AVG(nlp_no_pharmacotherapy), 1) AS pct_no_drug_therapy,
    ROUND(100.0 * AVG(nlp_started_drug), 1) AS pct_new_drug_started,
    ROUND(100.0 * AVG(nlp_smoking_advice), 1) AS pct_smoking_cessation_advised,
    ROUND(100.0 * AVG(nlp_diet_skip_meals), 1) AS pct_meal_skipping_counselled
FROM fact_clinical_notes
GROUP BY note_type
ORDER BY note_type;


-- Q27. Patients with high BP notes and no BP medication recorded
SELECT
    COUNT(DISTINCT n.patient_id) AS patients_with_bp_above_goal_note,
    COUNT(
        DISTINCT CASE
            WHEN NOT EXISTS (
                SELECT 1
                FROM fact_medications AS m
                WHERE m.patient_id = n.patient_id
                  AND m.therapy_area = 'Blood pressure'
            )
            THEN n.patient_id
        END
    ) AS of_which_no_bp_drug_ever
FROM fact_clinical_notes AS n
WHERE n.nlp_bp_above_goal = 1;


-- Q28. Symptoms by HbA1c group
SELECT
    hba1c_band,
    COUNT(*) AS visits,
    ROUND(100.0 * AVG(CASE WHEN n_symptoms > 0 THEN 1.0 ELSE 0 END), 1) AS pct_any_symptom,
    ROUND(AVG(n_symptoms), 2) AS avg_symptoms
FROM fact_visits
GROUP BY hba1c_band
ORDER BY MIN(hba1c_level);


-- Q29. Most common symptoms
-- This recursive query separates the semicolon-separated symptoms into individual rows.
WITH RECURSIVE split(visit_id, sym, rest) AS (
    SELECT
        visit_id,
        '',
        symptoms_reported || ';'
    FROM fact_visits
    WHERE symptoms_reported <> 'None reported'

    UNION ALL

    SELECT
        visit_id,
        SUBSTR(rest, 1, INSTR(rest, ';') - 1),
        SUBSTR(rest, INSTR(rest, ';') + 1)
    FROM split
    WHERE rest <> ''
)
SELECT
    sym AS symptom,
    COUNT(*) AS mentions,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM fact_visits), 1) AS pct_of_visits
FROM split
WHERE sym <> ''
GROUP BY sym
ORDER BY mentions DESC;


-- Q30. City performance scorecard
SELECT
    p.city,
    COUNT(*) AS patients,
    ROUND(100.0 * AVG(s.flag_single_visit_only), 1) AS pct_single_visit,
    ROUND(AVG(CASE WHEN s.has_followup = 1 THEN s.hba1c_delta END), 2) AS avg_a1c_change,
    ROUND(100.0 * AVG(s.reached_target_last), 1) AS pct_a1c_target_last,
    ROUND(100.0 * AVG(s.bp_controlled_last), 1) AS pct_bp_controlled_last,
    ROUND(AVG(s.avg_adherence), 1) AS avg_adherence,
    ROUND(100.0 * AVG(CASE WHEN s.priority_tier = 'Urgent review' THEN 1.0 ELSE 0 END), 1) AS pct_urgent_review
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
GROUP BY p.city
ORDER BY pct_bp_controlled_last;


-- Q31. Top 25 patients by priority score
SELECT
    s.patient_id,
    p.city,
    p.age,
    s.n_visits,
    s.hba1c_last,
    s.sbp_last,
    s.dbp_last,
    s.last_egfr,
    s.last_ldl_cholesterol,
    s.priority_score,
    s.priority_tier,
    s.last_visit
FROM patient_summary AS s
JOIN dim_patient AS p USING (patient_id)
ORDER BY s.priority_score DESC, s.hba1c_last DESC
LIMIT 25;


-- Q32. Visits by month
SELECT
    year_month,
    COUNT(*) AS visits,
    COUNT(DISTINCT patient_id) AS patients,
    ROUND(AVG(hba1c_level), 2) AS avg_hba1c
FROM fact_visits
GROUP BY year_month
ORDER BY year_month;
