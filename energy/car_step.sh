#!/usr/bin/env bash
set -euo pipefail
BASE="https://fleet-api.prd.na.vn.cloud.tesla.com/api/1"
umask 077
printf '%s' "$TESLA_PRIVATE_KEY" > /tmp/tesla-private.pem
printf '%s' "$TOKEN" > /tmp/tesla-token
export TESLA_KEY_FILE=/tmp/tesla-private.pem
export TESLA_TOKEN_FILE=/tmp/tesla-token
export PATH="$PATH:$(go env GOPATH)/bin"

VEHICLES=$(curl -sS "$BASE/vehicles" -H "Authorization: Bearer $TOKEN")
VIN=$(echo "$VEHICLES" | jq -r --arg id "$TESLA_VEHICLE_ID" '.response[] | select((.id|tostring)==$id or (.vehicle_id|tostring)==$id or .display_name=="Spirit of Fire") | .vin' | head -1)
if [ -z "$VIN" ] || [ "$VIN" = "null" ]; then
  echo "Could not resolve VIN"
  exit 1
fi
export TESLA_VIN="$VIN"
CAR_STATE=$(echo "$VEHICLES" | jq -r --arg id "$TESLA_VEHICLE_ID" --arg vin "$VIN" '.response[] | select((.id|tostring)==$id or (.vehicle_id|tostring)==$id or .vin==$vin or .display_name=="Spirit of Fire") | .state' | head -1)
LIVE=$(curl -sS "$BASE/energy_sites/$SITE/live_status" -H "Authorization: Bearer $TOKEN")
PW=$(echo "$LIVE" | jq -r '.response.percentage_charged // 0')
SOLAR=$(echo "$LIVE" | jq -r '.response.solar_power // 0')
GRID=$(echo "$LIVE" | jq -r '.response.grid_power // 0')
SURPLUS=$(echo "$GRID" | awk '{printf "%.0f", -$1}')
MIN="${MIN:-$(TZ='Australia/Sydney' date +%M)}"
MIN_W=1150

LAST_PLUGGED=""
LAST_SOC=""
if [ -n "${GH_PAT:-}" ]; then
  PRES=$(curl -sS -H "Authorization: token $GH_PAT" -H "Accept: application/vnd.github.raw" \
    "https://api.github.com/repos/${GITHUB_REPOSITORY}/contents/energy/car_presence.json?ref=main" || true)
  LAST_PLUGGED=$(echo "$PRES" | jq -r 'if .plugged==false then "false" elif .plugged==true then "true" else empty end' 2>/dev/null || true)
  LAST_SOC=$(echo "$PRES" | jq -r 'if .soc == null or .soc == "" then empty else .soc end' 2>/dev/null || true)
  echo "presence_last plugged=${LAST_PLUGGED:-unknown} soc=${LAST_SOC:-unknown} ts=$(echo "$PRES" | jq -r '.ts // empty' 2>/dev/null || true)"
fi

echo "wake_gate hour=$HOUR min=$MIN pw=$PW solar_w=$SOLAR surplus_w=$SURPLUS min_w=$MIN_W state=${CAR_STATE:-unknown} last_plugged=${LAST_PLUGGED:-unknown} last_soc=${LAST_SOC:-unknown}"
should_wake=0
case "$HOUR" in
  11|18) should_wake=1; echo "wake_gate: $HOUR fixed window" ;;
  08|09|10)
    if [ -n "${LAST_SOC:-}" ] && awk -v s="$LAST_SOC" 'BEGIN { exit !(s+0 >= 90) }'; then
      echo "wake_gate: skip morning car-first, last soc=$LAST_SOC >= 90"
    elif [ "$CAR_STATE" = "online" ]; then
      should_wake=1; echo "wake_gate: already online"
    elif [ "$LAST_PLUGGED" = "false" ]; then
      echo "wake_gate: last poll unplugged — skip wake (assumed not at home)"
    elif awk -v pw="$PW" -v sol="$SOLAR" 'BEGIN { exit !((pw+0) > 8 || (sol+0) >= 1200) }'; then
      should_wake=1; echo "wake_gate: morning PW drain or solar available"
    else
      echo "wake_gate: skip wake (low PW and low solar)"
    fi
    ;;
  14|15|16|17)
    if [ "$CAR_STATE" = "online" ]; then
      should_wake=1; echo "wake_gate: already online"
    elif [ "$LAST_PLUGGED" = "false" ]; then
      echo "wake_gate: last poll unplugged — skip wake (assumed not at home)"
    elif awk -v pw="$PW" -v s="$SURPLUS" -v m="$MIN_W" 'BEGIN { exit !((pw+0) >= 95 && (s+0) >= m) }'; then
      should_wake=1; echo "wake_gate: surplus"
    else
      echo "wake_gate: skip wake"
    fi
    ;;
esac
if [ "$should_wake" -ne 1 ]; then
  rm -f /tmp/tesla-private.pem /tmp/tesla-token
  exit 0
fi

if [ "$CAR_STATE" != "online" ]; then
  echo "Waking vehicle..."
  curl -sS -X POST "$BASE/vehicles/$VIN/wake_up" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" -d '{}' >/dev/null || true
  for i in 1 2 3 4 5 6; do
    STATE=$(curl -sS "$BASE/vehicles/$VIN" -H "Authorization: Bearer $TOKEN" | jq -r '.response.state // empty')
    echo "state=$STATE"
    [ "$STATE" = "online" ] && break
    sleep 10
  done
fi

set_limit() {
  local pct="$1"; set +e; OUT=$(tesla-control charging-set-limit "$pct" 2>&1); RC=$?; set -e; echo "$OUT"
  [ "$RC" -eq 0 ] && return 0
  echo "$OUT" | grep -qi already_set && return 0
  return "$RC"
}
tesla_ok() {
  set +e; OUT=$(tesla-control "$@" 2>&1); RC=$?; set -e; echo "$OUT"
  [ "$RC" -eq 0 ] && return 0
  echo "$OUT" | grep -Eiq 'already_set|is_charging|complete|requested|not_charging|disconnected|no_power' && return 0
  return "$RC"
}

save_presence() {
  local st soc pl ts sha content
  st=$(echo "$DATA" | jq -r '.response.charge_state.charging_state // "Unknown"')
  soc=$(echo "$DATA" | jq -r '.response.charge_state.battery_level // null')
  if echo "$st" | grep -Eiq 'disconnected|^$|unknown'; then pl=false; else pl=true; fi
  echo "presence_now plugged=$pl state=$st soc=$soc"
  [ -z "${GH_PAT:-}" ] && return 0
  ts=$(TZ=Australia/Sydney date +%Y-%m-%dT%H:%M:%S%z)
  sha=$(curl -sS -H "Authorization: token $GH_PAT" -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${GITHUB_REPOSITORY}/contents/energy/car_presence.json?ref=main" | jq -r .sha)
  content=$(jq -n --argjson plugged "$pl" --arg state "$st" --arg ts "$ts" --argjson soc "$soc" \
    '{plugged:$plugged,state:$state,soc:$soc,ts:$ts}' | base64 -w0)
  curl -sS -X PUT -H "Authorization: token $GH_PAT" -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${GITHUB_REPOSITORY}/contents/energy/car_presence.json" \
    -d "{\"message\":\"Update car presence plugged=$pl\",\"content\":\"$content\",\"sha\":\"$sha\"}" \
    | jq '{ok:(.commit.sha!=null),sha:.commit.sha}'
}

LIVE=$(curl -sS "$BASE/energy_sites/$SITE/live_status" -H "Authorization: Bearer $TOKEN")
DATA=$(curl -sS "$BASE/vehicles/$VIN/vehicle_data?endpoints=charge_state" -H "Authorization: Bearer $TOKEN")
save_presence || true

if [ "$HOUR" = "11" ]; then
  set_limit 90; tesla_ok charging-set-amps 20; tesla_ok charging-start || true
  rm -f /tmp/tesla-private.pem /tmp/tesla-token
  exit 0
fi

cat > /tmp/solar_plan.py <<'PY'
import json, sys

hour = sys.argv[1]
minute = int(sys.argv[2])
live = json.load(open(sys.argv[3])).get("response") or {}
cs = (json.load(open(sys.argv[4])).get("response") or {}).get("charge_state") or {}

solar = float(live.get("solar_power") or 0)
grid = float(live.get("grid_power") or 0)   # +import / -export
batt = float(live.get("battery_power") or 0)  # +discharge / -charge
pw = float(live.get("percentage_charged") or 0)
soc = cs.get("battery_level")
state = (cs.get("charging_state") or "")
amps_now = float(cs.get("charger_actual_current") or 0)
volts = float(cs.get("charger_voltage") or 0)
phases_raw = cs.get("charger_phases") or 1
try:
    phases_raw = int(phases_raw)
except Exception:
    phases_raw = 1
phases = 3 if phases_raw >= 2 else 1
volts = volts if volts > 50 else 230.0
car_w = amps_now * volts * phases if state == "Charging" else 0.0
surplus_export = car_w - grid
solar_net = car_w - grid - batt  # solar over house load (incl. power going to PW)
plugged = state not in ("Disconnected", "", "Unknown")
pw_full = pw >= 95
pw_keep = pw >= 90  # hysteresis floor while already charging
pw_capacity_wh = 10226.0
pw_floor_pct = 6.0
pw_max_w = 4500.0
buffer_w = 300.0
watts_per_amp = volts * phases
min_w = 5 * watts_per_amp

print(
    f"hour={hour}:{minute:02d} pw={pw:.1f}% solar={solar:.0f}W grid={grid:.0f}W batt={batt:.0f}W "
    f"car={car_w:.0f}W solar_net={solar_net:.0f}W export_surplus={surplus_export:.0f}W "
    f"soc={soc} state={state} plugged={plugged}",
    file=sys.stderr,
)

def emit(action, amps=0, limit=0, reason=""):
    print(json.dumps({"action": action, "amps": int(amps), "limit": int(limit), "reason": reason, "soc": soc}))

# Unplugged / Unknown first: never fail the job on no_soc.
if not plugged:
    if hour == "18":
        emit("skip", reason="end of afternoon solar window, car not plugged in")
    else:
        emit("skip", reason="car not plugged in")
    sys.exit(0)

if soc is None:
    emit("skip", reason="no_soc")
    sys.exit(0)

# 18:00 fixed end-of-solar stop
if hour == "18":
    emit("stop_free", reason="end of 2-6pm solar window", limit=max(50, int(soc) - 2))
    sys.exit(0)

# Morning car-first mode (08:00-10:59): solar to car first + drain PW toward 6% by 11:00, limit 90%, max 20A
if hour in ("08", "09", "10"):
    if soc >= 90:
        emit("stop" if state == "Charging" else "skip", reason="car already at or above 90%")
        sys.exit(0)
    if pw <= pw_floor_pct and grid > 150:
        emit("stop" if state == "Charging" else "skip", reason=f"PW {pw:.1f}% <= {pw_floor_pct:.0f}% and importing {grid:.0f}W from grid")
        sys.exit(0)

    usable_wh = max(0.0, (pw - pw_floor_pct) / 100.0 * pw_capacity_wh)
    hours_left = max(0.5, 11.0 - (int(hour) + minute / 60.0))
    pw_drain_w = min(pw_max_w, usable_wh / hours_left) if pw > pw_floor_pct else 0.0
    target_w = solar_net + pw_drain_w - buffer_w

    if target_w < min_w:
        emit("stop" if state == "Charging" else "skip", reason=f"morning budget {target_w:.0f}W below 5A ({min_w:.0f}W); avoiding grid")
        sys.exit(0)

    amps = min(20, int(target_w / watts_per_amp))
    if amps < 5:
        emit("stop" if state == "Charging" else "skip", reason=f"morning amps {amps}A below 5A; avoiding grid")
        sys.exit(0)

    emit(
        "solar",
        amps=amps,
        limit=90,
        reason=f"morning car-first: solar_net {solar_net:.0f}W + pw_drain {pw_drain_w:.0f}W - {buffer_w:.0f}W buf -> {amps}A (~{amps * watts_per_amp:.0f}W, cap 20A)",
    )
    sys.exit(0)

# Afternoon Powerwall-first solar mode (14:00-17:59): start PW >= 95%, hold >= 90% while charging, cap 85%, max 16A
if hour == "14" and soc >= 85:
    emit("stop_free", reason="end free window, car already >=85%", limit=max(50, int(soc) - 2))
    sys.exit(0)

if soc >= 85:
    emit("stop" if state == "Charging" else "skip", reason="car already at or above 85%")
    sys.exit(0)

if state == "Charging":
    if not pw_keep:
        emit("stop", reason=f"Powerwall {pw:.1f}% below 90% hysteresis floor, solar should refill it")
        sys.exit(0)
elif not pw_full:
    emit("skip", reason=f"Powerwall {pw:.1f}% below 95% start threshold, solar should fill it first")
    sys.exit(0)

if surplus_export < min_w:
    emit("stop" if state == "Charging" else "skip", reason=f"surplus {surplus_export:.0f}W below {min_w:.0f}W")
    sys.exit(0)

amps = int((surplus_export - buffer_w) / watts_per_amp)
if amps < 5:
    emit("stop" if state == "Charging" else "skip", reason=f"surplus after buffer below 5A ({min_w:.0f}W)")
    sys.exit(0)
amps = min(16, amps)
emit("solar", amps=amps, limit=85, reason=f"divert ~{amps * watts_per_amp:.0f}W to car (cap 16A)")
PY
printf '%s' "$LIVE" > /tmp/live.json
printf '%s' "$DATA" > /tmp/car.json
PLAN=$(python3 /tmp/solar_plan.py "$HOUR" "$MIN" /tmp/live.json /tmp/car.json)
echo "$PLAN"
ACTION=$(echo "$PLAN" | jq -r .action)
REASON=$(echo "$PLAN" | jq -r .reason)
case "$ACTION" in
  solar) AMPS=$(echo "$PLAN" | jq -r .amps); LIMIT=$(echo "$PLAN" | jq -r .limit); set_limit "$LIMIT"; tesla_ok charging-set-amps "$AMPS"; tesla_ok charging-start || true ;;
  stop_free) LIMIT=$(echo "$PLAN" | jq -r .limit); set_limit "$LIMIT"; tesla_ok charging-stop || true ;;
  stop) tesla_ok charging-stop || true ;;
  skip|error) echo "No car action ($REASON)" ;;
  *) echo "Planner error: $PLAN"; exit 1 ;;
esac
rm -f /tmp/tesla-private.pem /tmp/tesla-token
