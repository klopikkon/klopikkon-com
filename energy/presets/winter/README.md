# Winter Preset (Previous Setup — Saved 2026-12-28)

Exact backup of the Powerwall + Spirit of Fire schedule before switching to the summer car-first / morning PW-drain setup.

## What This Preset Does
- **Overnight (04:00–06:00):** Same (04:00 fill to 60% if <40%; 05:00 stop if ≥60%; 06:00 Self-Powered / 5%).
- **Morning (09:00–10:30):** Powerwall-first solar diversion (only when PW ≥ 95%, export ≥ 1,150 W, last SoC ≤ 80%, car limit 85%, cap 16 A).
- **Free Grid Window (11:00–14:00):** PW Backup / 100%, car 90% / 20 A.
- **Afternoon (14:00–15:30):** Powerwall-first solar diversion (PW ≥ 95%, car limit 85%, cap 16 A).
- **Stop (16:00):** Stop charging and drop car limit to `max(50, SoC - 2)`.

## Matching cron-job.org Expressions (Australia/Melbourne)
- **Powerwall solar:** `1,31 9-10,14-15 * * *`
- **Powerwall Powerwall hourly:** `1 4-6,11,16-17 * * *`

## Original Git Parent Commits
- Workflow (`.github/workflows/tesla-powerwall.yml`): `c8cb8887e6f15ee5027c66d1cba8d9146f4b350b`
- Script (`energy/car_step.sh`): `65aaf9230716295ac0483ac08f8a669a5a008d42`

## How to Switch Back for Winter
1. Copy `energy/presets/winter/tesla-powerwall.yml` → `.github/workflows/tesla-powerwall.yml`
2. Copy `energy/presets/winter/car_step.sh` → `energy/car_step.sh`
3. Commit and push to `main`.
4. Update the two `cron-job.org` expressions above.