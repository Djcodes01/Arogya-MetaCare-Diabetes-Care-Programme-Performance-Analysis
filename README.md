# Arogya-MetaCare-Diabetes-Care-Programme-Performance-Analysis

## What is this project?
Arogya MetaCare is a diabetes care programme that runs in 18 Indian cities and has 15,000 patients.
Leadership asked one question: **"How well is our care programme working, for whom, and what should we change?"**

I cleaned the data, analysed it with SQL, and built a Power BI dashboard to answer it.

## The data
Seven tables: patients, visits, lab results, medicines, app activity logs, providers and clinical notes.
That is about 15,000 patients and more than 350,000 records.

## What I did
1. **Cleaned the data** in Excel and Python (blank values, mislabelled columns, unusual values).
2. **Analysed it with SQL**: 32 queries on outcomes, follow-up visits, medicines and patient behaviour.
3. **Built a Power BI dashboard** with 5 pages: Overview, Clinical outcomes, Care delivery, App & behaviour, and Care gaps & actions.
4. **Wrote recommendations** for the programme.

## What I found
- **Blood sugar is improving a little.** Average HbA1c fell from 6.94% to 6.69%, and patients reaching the target rose from 54% to 67%.
- **The sickest patients improved most.** Patients starting at 9% or higher improved by 1.16 points. Patients already well controlled barely changed.
- **Blood pressure is the biggest gap.** Only about 1 in 3 patients has controlled blood pressure, and 23.5% of patients with severe high blood pressure have never had a BP medicine on record.
- **Many patients stop coming.** 12% never came back after the first visit, and about 81% have not been seen in over 200 days.
- **Patients come back late.** Follow-ups happen about 6 weeks later than doctors planned.
- **Taking medicine on time matters more than app use.** Patients with the highest adherence improved by 0.40 points, against 0.09 for the lowest. How much the app was used made no difference.
- **Cities and doctors are not the main problem.** Results are similar across all 18 cities, and no provider stands out once patient health at the start is accounted for.

## What I recommend
1. Start a clear treatment plan for high blood pressure.
2. Send reminders to patients who have stopped coming.
3. Change treatment sooner when blood sugar stays high.
4. Use the app to support taking medicines on time.
5. Check cholesterol and kidney tests regularly, and review patients who need them.
6. Record eye and foot checks in the data.
7. Spread the workload more evenly across providers.

## Dashboard pages
| Page | Question it answers |
|---|---|
| Overview | Who is in the programme? |
| Clinical outcomes | Are patients getting better, and which ones? |
| Care delivery | Are visits and medicines managed well? |
| App & behaviour | Does the app help? What affects results? |
| Care gaps & actions | Which patients need attention first? |

## Tools used
Excel · Python · SQL · Power BI (DAX)

## A note on accuracy
I used AI tools as an assistant for drafting code and queries. I checked every number in the final report myself, using SQL, Excel or a second calculation.

## Limits of this analysis
- The data shows patterns, not proof of cause. There is no comparison group.
- The "not seen in 200 days" figure should be confirmed against how the data was extracted.
- App and lifestyle data come from patient self-reports and cover only the first months.

## 📊 Dashboard Preview

### Executive Summary

![Arogya MetaCare Executive Summary](arogya metacare.png)
