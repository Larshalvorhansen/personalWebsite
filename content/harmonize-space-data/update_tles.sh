#!/bin/sh
# Refresh data/tles.txt from CelesTrak for the satellites the page tracks.
# Optional: the page also fetches fresh elements from CelesTrak itself. Use this to keep the shipped copy current.
# Run it from cron every few hours, for example:
#   17 */6 * * *  /var/www/html/space/update_tles.sh
# CelesTrak updates about every two hours and asks clients not to fetch
# the same data more often than that.
set -eu

# NORAD catalogue numbers: HYPSO-2, NorSat-1, NorSat-2, NorSat-3, NorSat-4, ISS, ASBM-1, ASBM-2.
# New numbers added here show up for first-time visitors; returning visitors keep their own list.
CATNRS="60531 42826 42828 48272 62702 25544 60422 60423"

DIR=$(cd "$(dirname "$0")" && pwd)
OUT="$DIR/data/tles.txt"
TMP="$OUT.tmp"
trap 'rm -f "$TMP"' EXIT
: > "$TMP"

# Copy a satellite's previous elements from the current file, so one failed download doesn't drop it.
keep_old() {
  [ -f "$OUT" ] || return 0
  awk -v n="$1" '{ l[NR] = $0 } END { for (i = 1; i <= NR; i++) if (substr(l[i], 1, 2) == "1 " && substr(l[i], 3, 5) + 0 == n + 0) { if (i > 1 && substr(l[i-1], 1, 2) != "2 ") print l[i-1]; print l[i]; print l[i+1] } }' "$OUT" >> "$TMP"
}

for n in $CATNRS; do
  if body=$(curl -fsS --max-time 30 "https://celestrak.org/NORAD/elements/gp.php?CATNR=$n&FORMAT=TLE"); then
    if printf '%s\n' "$body" | tr -d '\r' | grep -q '^1 '; then
      printf '%s\n' "$body" | tr -d '\r' >> "$TMP"
    else
      echo "no elements for $n (decayed or unknown); keeping the previous ones" >&2
      keep_old "$n"
    fi
  else
    echo "download failed for $n; keeping the previous elements" >&2
    keep_old "$n"
  fi
  sleep 2
done

if grep -q '^1 ' "$TMP"; then
  chmod 644 "$TMP"
  mv "$TMP" "$OUT"
  trap - EXIT
  echo "updated $(grep -c '^1 ' "$OUT") satellites in $OUT"
else
  echo "nothing downloaded; kept the old $OUT" >&2
  exit 1
fi
