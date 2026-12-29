# Director cost baseline (Wrap-Up Film v2)

What the director (#328) really costs per memory, measured on the hosted project so
the same memories can be compared after a change.

The baseline sent **full-size files**. Since #672 the photo-analysis call gets the
**512 px copies** the app stores (see the estimate below). The plan call
doesn't see images, so its cost shouldn't change.

## Setup at the time of measuring

| | |
|---|---|
| Date | 2026-11-08 |
| Supabase plan | Free: no image transforms, so photos go to Anthropic **full size** |
| Model (both calls) | `claude-sonnet-5`, $2 / $10 per MTok in / out (`PRICE_PER_MTOK`, `director.ts`) |
| Analysis | Batches of 20 photos, at most 120 photos per memory (`MAX_ANALYSED_PHOTOS`), cached per photo |
| Code | `main` after #337 |

## Baseline: first run per memory (analysis + plan)

The first run pays for analysing every photo. Later runs only pay for the plan.

| Memory | Days | Photos (total / analysed) | Analysis in / out tokens | **Input tokens per photo** | Analysis cost | Plan attempts | Plan in / out tokens | Plan cost | **Total** |
|---|---|---|---|---|---|---|---|---|---|
| Оман | 10 | 194 / 119 (+1 failed, 120 sent) | 579,286 / 13,535 | **~4,830** | $1.294 | 1 | 24,151 / 3,475 | $0.083 | **$1.377** |
| Мое день рождение, 29 | 2 | 21 / 21 | 89,932 / 2,412 | **~4,280** | $0.204 | 2 | 12,492 / 2,880 | $0.054 | **$0.258** |
| ADE-Amsterdam 2026 | 3 | 30 / 28 | ~132,600 / ~3,550 ¹ | **~4,740** ¹ | ~$0.30 ¹ | 2 | ~15,900 / ~4,170 ¹ | ~$0.074 ¹ | **$0.374** |

¹ Amsterdam's first run was only logged as one total (148,531 in / 7,718 out, $0.3742).
The split assumes its two plan calls were the same size as its later two-attempt rerun (15,895 / 4,171).

**Bottom line:** full-size photos cost **~4,300–4,800 input tokens per photo**, about
**$0.01 per photo**. That's ~$1.30 for a memory at the 120-photo cap.

## Baseline: plan-only reruns (analysis cached)

| Memory | Plan attempts | In / out tokens | Cost |
|---|---|---|---|
| ADE-Amsterdam 2026 | 2 | 15,895 / 4,171 | $0.074 |
| Мое день рождение, 29 | 1 | 6,192 / 1,460 | $0.027 |
| Оман | 1 | 24,151 / 3,475 | $0.083 |

## Small copies (#672, 2026-12-29): estimate

Since #672 the Director gets the 512 px copies the app stores, on any Supabase plan, so
the Pro upgrade no longer changes this cost. Not measured yet; worked out from Anthropic's
formula, `ceil(width / 28) x ceil(height / 28)` tokens an image, at most 4,784:

- a full-size photo sits at or near that cap, which matches the ~4,300-4,800 above;
- a 512 x 384 copy is 266 tokens, a 288 x 512 one 209. With the prompt's share, about
  350 input tokens a photo.

The descriptions Claude writes (output) and the plan call cost the same as before.

| Memory | Photos sent | Measured before | Estimated with small copies |
|---|---|---|---|
| Оман | 120 | $1.377 | ~$0.30 |
| ADE-Amsterdam 2026 | 28 | $0.374 | ~$0.13 |
| Мое день рождение, 29 | 21 | $0.258 | ~$0.09 |

Fill in the measured numbers under "Results with small copies" after the first real run.

## How to measure it

1. **Confirm the small copies are used.** A director run should cost far less per photo
   than the baseline.
2. **Make the director analyse photos again.** Analyses are cached per photo, so rerunning
   these memories would only pay for the plan and show nothing new. Either:
   - run the director on a memory that has **never been analysed** (simplest), or
   - delete one memory's cached rows, which is a write to the live database (dashboard
     SQL editor, owner's decision):
     `delete from photo_analysis where trip_id = '<trip id>';`
     then **Re-run director** in the Plan inspector.
3. **Read the result** with the query below and fill in a row below.
   Compare **input tokens per photo** (analysis input ÷ photos sent). That number
   isolates the image-size effect.

```sql
-- Latest director run per memory: photos, per-call tokens, cost.
select t.name,
       t.start_date, t.end_date,
       (select count(*) from photos p where p.trip_id = t.id)  as photos_total,
       w.director->>'ran_at'                                   as ran_at,
       w.director->>'status'                                   as status,
       w.director->'attempts'                                  as attempts,
       w.director->'photos'                                    as photos,
       w.director->'usage'->'calls'                            as calls,
       w.director->'usage'->'estimated_usd'                    as usd
from wrap_ups w
join trips t on t.id = w.trip_id
where w.director is not null
order by w.director->>'ran_at' desc;
```

`director.usage.calls` lists each Anthropic call (`analysis` / `plan`) with its tokens.
Only the latest run per memory is stored. Older runs are only in the `generate_wrap_up`
logs (`director_usage` lines).

## Results with small copies

_To fill in after the first real run._

| Memory | Photos sent | Analysis in / out tokens | Input tokens per photo | Analysis cost | Total |
|---|---|---|---|---|---|
| | | | | | |
