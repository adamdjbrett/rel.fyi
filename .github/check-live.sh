#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
site=https://www.rel.fyi

check_url() {
  local url=$1 expected=$2 actual status
  if actual=$(curl -sS --connect-timeout 5 --max-time 10 -o "$work/body" \
    -w '%{http_code} %{redirect_url}' "$url"); then
    if [[ "$actual" != "$expected" ]]; then
      echo "$url returned $actual (expected $expected)"
      return 1
    fi
  else
    status=$?
    case $status in
      35|60) echo "$url TLS failed (curl $status). Check the certificate for this hostname." ;;
      *) echo "$url could not be reached (curl $status)." ;;
    esac
    return 1
  fi
}

verify() {
  check_url 'https://rel.fyi/about/?check=deploy' "301 $site/about/?check=deploy" || return 1
  check_url "$site/nate" '301 https://www.linkedin.com/in/nethanial-belmont-315627233/' || return 1
  check_url "$site/watch" '301 https://docs.google.com/forms/d/e/1FAIpQLSf3p8ULB61DXWcd2F2Ux7p2bYJfQ_n10IPBOToSY625u6TMYg/viewform?usp=sf_link' || return 1
  check_url "$site/mtsu" '301 https://www.mtsu.edu/program/religious-studies-b-s/' || return 1
  check_url "$site/rr" '301 https://readingreligion.org/guidelines/' || return 1
  check_url "$site/mr" '301 https://ezproxy.mtsu.edu/login?url=https://browzine.com/libraries/495/journals/35944/issues/6821701' || return 1
  check_url "$site/" '301 https://www.mtsu.edu/program/religious-studies-b-s/' || return 1
}

for attempt in {1..12}; do
  if verify; then
    echo "Verified $site and public routing."
    exit 0
  fi
  if (( attempt < 12 )); then sleep 10; fi
done
echo '::error::Public checks failed. Inspect DNS and TLS, then rerun verification without uploading.'
exit 1
