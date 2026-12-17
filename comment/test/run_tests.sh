#!/bin/bash
set -uo pipefail
SCRIPT=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
HERE=$(cd "$(dirname "$0")" && pwd)
FX=$HERE/fixtures
REPO=MilesCranmer/AirspeedVelocity.jl
RUN_ID=44916785544
SHA=616f60c9e6cdd4ee9d4878d8eb0319efa1fe83dd
OTHER_SHA=def4560000000000000000000000000000000000
BOT_V1=7064572289
BOT_V110=7064591759
BOT='"github-actions[bot]"'
ZWSP=$(printf '\342\200\213')
pass=0 fail=0

setup() {
  C=$(mktemp -d /tmp/asv-harness.XXXXXX)
  R="$C/responses/GET/repos/$REPO"
  mkdir -p "$R/actions/runs/$RUN_ID" "$R/actions/artifacts" "$R/pulls" "$R/issues/167" "$C/tmp"
  event '.'
  open_pulls "$(cat "$FX/pulls.open-head-abhro-pkg-api.json")"
  live_pull 167 "$SHA"
  comments "$(cat "$FX/comments.pr167.json")"
}
event() { jq "{action: \"completed\", workflow_run: ($1)}" "$FX/workflow_run.fork-pr167.json" > "$C/event.json"; }
artifacts() {
  local i=101 items=""
  for n in "$@"; do items="$items${items:+,}{\"id\":$i,\"name\":\"$n\",\"expired\":false}"; i=$((i + 1)); done
  echo "{\"total_count\":$#,\"artifacts\":[$items]}" > "$R/actions/runs/$RUN_ID/artifacts.resp"
}
results_zip() {
  local w; w=$(mktemp -d)
  cp "$2" "$w/body.md"
  mkdir -p "$R/actions/artifacts/$1"
  (cd "$w" && zip -q a.zip body.md && mv a.zip "$R/actions/artifacts/$1/zip.resp")
}
raw_zip() {
  mkdir -p "$R/actions/artifacts/$1"
  (cd "$2" && zip -q -y -r a.zip . && mv a.zip "$R/actions/artifacts/$1/zip.resp")
}
open_pulls() { echo "$1" > "$R/pulls.resp"; }
live_pull() {
  echo "{\"number\":$1,\"state\":\"open\",\"head\":{\"sha\":\"$2\",\"repo\":{\"full_name\":\"abhro/AirspeedVelocity.jl\"}},\"base\":{\"repo\":{\"full_name\":\"$REPO\"}}}" > "$R/pulls/$1.resp"
}
comments() {
  echo "$1" > "$R/issues/167/comments.page1.resp"
  rm -f "$R/issues/167/comments.page2.resp"
  if [ $# -ge 2 ]; then echo "$2" > "$R/issues/167/comments.page2.resp"; fi
}
golden() { cp "$FX/body.julia-v1.golden.md" "$1"; }
v110() { sed 's/^## Benchmark Results (Julia v1)$/## Benchmark Results (Julia v1.10)/' "$FX/body.julia-v1.golden.md" > "$1"; }
run() {
  (cd "$C/tmp" && env -i PATH="$HERE/bin:/usr/bin:/bin:/opt/homebrew/bin" HOME="$C" FAKE_GH_DIR="$C" \
    GH_TOKEN=dummy GITHUB_REPOSITORY="$REPO" GITHUB_EVENT_PATH="$C/event.json" RUNNER_TEMP="$C/tmp" \
    /bin/bash "$SCRIPT") > "$C/out.log" 2>&1
  CODE=$?
}
nwrites() { ls "$C/writes" 2>/dev/null | grep -c '\.json$' || true; }
target() { cat "$C/writes/$1.target"; }
posted() { jq -j .body "$C/writes/$1.json"; }
urldecode() { local s=${1//+/ }; printf '%b' "${s//%/\\x}"; }
pulls_head() {
  local line q p parts
  line=$(grep -m1 "^GET repos/$REPO/pulls?" "$C/calls.log") || return 1
  q=${line#*\?}
  IFS='&' read -ra parts <<< "$q"
  for p in "${parts[@]}"; do case $p in head=*) urldecode "${p#head=}"; return 0 ;; esac; done
  return 1
}
check() {
  local name=$1; shift
  if "$@"; then pass=$((pass + 1)); echo "PASS $name"
  else
    fail=$((fail + 1)); echo "FAIL $name (exit $CODE)"
    tail -20 "$C/out.log" | sed 's/^/    out: /'
    [ -f "$C/calls.log" ] && sed 's/^/    call: /' "$C/calls.log"
  fi
}

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"; event '.event = "push"'
run
check not_pull_request eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"; event '.head_repository = null'
run
check deleted_fork eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts benchmark-plots-1
run
check no_results eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ] && grep -q "actions/runs/$RUN_ID/artifacts" "$C/calls.log" && ! grep -q "artifacts/101/zip" "$C/calls.log"'

setup; artifacts benchmark-plots-1 airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 102 "$C/b1"
run
check fork_updates_existing eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(target 0)" = "PATCH repos/$REPO/issues/comments/$BOT_V1" ] && [ "$(posted 0)" = "$(cat "$C/b1")" ] && ! grep -q "artifacts/101/zip" "$C/calls.log" && [ "$(pulls_head)" = "abhro:pkg-api" ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"; comments '[]'
run
check fork_creates_new eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(target 0)" = "POST repos/$REPO/issues/167/comments" ] && [ "$(posted 0)" = "$(cat "$C/b1")" ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"
comments '[{"id":556,"user":{"login":"mallory"},"body":"## Benchmark Results (Julia v1)\nfake"}]'
run
check other_author eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(target 0)" = "POST repos/$REPO/issues/167/comments" ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"
comments "[{\"id\":$BOT_V110,\"user\":{\"login\":$BOT},\"body\":\"## Benchmark Results (Julia v1.10)\\nold\"}]"
run
check distinct_versions eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(target 0)" = "POST repos/$REPO/issues/167/comments" ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"
comments '[{"id":1,"user":{"login":"alice"},"body":"hi"}]' "[{\"id\":555,\"user\":{\"login\":$BOT},\"body\":\"## Benchmark Results (Julia v1)\\nold\"}]"
run
check comment_on_page2 eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(target 0)" = "PATCH repos/$REPO/issues/comments/555" ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"
open_pulls "$(jq --arg s $OTHER_SHA '.[0].head.sha = $s' "$FX/pulls.open-head-abhro-pkg-api.json")"
run
check stale_head eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ] && grep -q "^GET repos/$REPO/pulls?" "$C/calls.log"'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"; live_pull 167 $OTHER_SHA
run
check head_moved_before_write eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ] && grep -q "^GET repos/$REPO/pulls/167" "$C/calls.log"'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"; open_pulls '[]'
run
check no_open_pr eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ] && grep -q "^GET repos/$REPO/pulls?" "$C/calls.log"'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"
open_pulls "$(jq '. + [.[0] | .number = 168]' "$FX/pulls.open-head-abhro-pkg-api.json")"
run
check ambiguous_prs eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ] && grep -q "^GET repos/$REPO/pulls?" "$C/calls.log"'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"
open_pulls "$(jq '.[0].head.repo.full_name = "abhro/Other.jl"' "$FX/pulls.open-head-abhro-pkg-api.json")"
run
check other_head_repo eval '[ $CODE = 0 ] && [ "$(nwrites)" = 0 ] && grep -q "^GET repos/$REPO/pulls?" "$C/calls.log"'

setup; artifacts airspeedvelocity-results-julia-1 airspeedvelocity-results-julia-1.10
golden "$C/b1"; v110 "$C/b2"; results_zip 101 "$C/b1"; results_zip 102 "$C/b2"
run
two_ok() {
  [ $CODE = 0 ] && [ "$(nwrites)" = 2 ] || return 1
  local i seen=""
  for i in 0 1; do
    case $(target $i) in
      "PATCH repos/$REPO/issues/comments/$BOT_V1") [ "$(posted $i)" = "$(cat "$C/b1")" ] || return 1; seen="$seen v1" ;;
      "PATCH repos/$REPO/issues/comments/$BOT_V110") [ "$(posted $i)" = "$(cat "$C/b2")" ] || return 1; seen="$seen v110" ;;
      *) return 1 ;;
    esac
  done
  case $seen in *v1\ *v110*|*v110*v1) return 0 ;; esac
  return 1
}
check two_versions two_ok

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; printf '\nping @MilesCranmer and @JuliaLang/team\n' >> "$C/b1"
results_zip 101 "$C/b1"; comments '[]'
run
check mentions_neutralized eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && posted 0 | grep -qF "@${ZWSP}MilesCranmer" && posted 0 | grep -qF "@${ZWSP}JuliaLang/team" && ! posted 0 | grep -qF "@MilesCranmer"'

setup; artifacts airspeedvelocity-results-julia-1; printf '# Free crypto\n@everyone\n' > "$C/b1"; results_zip 101 "$C/b1"
run
check bad_header eval '[ $CODE != 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts airspeedvelocity-results-julia-1; printf '## Benchmark Results (Julia v1) @team)\n\nx\n' > "$C/b1"; results_zip 101 "$C/b1"
run
check header_injection eval '[ $CODE != 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts airspeedvelocity-results-julia-1; mkdir "$C/w"; ln -s /etc/hosts "$C/w/body.md"; raw_zip 101 "$C/w"
run
check symlink_body eval '[ $CODE != 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts airspeedvelocity-results-julia-1; mkdir "$C/w"; echo hi > "$C/w/other.md"; raw_zip 101 "$C/w"
run
check missing_body eval '[ $CODE != 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts airspeedvelocity-results-julia-1
{ echo "## Benchmark Results (Julia v1)"; echo; head -c 300000 /dev/zero | tr '\0' x; echo; } > "$C/b1"; results_zip 101 "$C/b1"
run
check oversized_rejected eval '[ $CODE != 0 ] && [ "$(nwrites)" = 0 ]'

setup; artifacts airspeedvelocity-results-julia-1
{ echo "## Benchmark Results (Julia v1)"; echo; head -c 70000 /dev/zero | tr '\0' x; echo; } > "$C/b1"; results_zip 101 "$C/b1"; comments '[]'
run
check truncated_to_limit eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(jq -r ".body | length" "$C/writes/0.json")" -le 65536 ] && [ "$(posted 0 | head -n 1)" = "## Benchmark Results (Julia v1)" ]'

setup; artifacts airspeedvelocity-results-julia-1 airspeedvelocity-results-julia-x
golden "$C/b1"; printf '# not results\n' > "$C/b2"; results_zip 101 "$C/b1"; results_zip 102 "$C/b2"
run
check valid_posted_invalid_fails eval '[ $CODE != 0 ] && [ "$(nwrites)" = 1 ] && [ "$(target 0)" = "PATCH repos/$REPO/issues/comments/$BOT_V1" ]'

setup; artifacts airspeedvelocity-results-julia-1; golden "$C/b1"; results_zip 101 "$C/b1"; event '.head_branch = "feat/a&b#c"'
run
check branch_is_url_encoded eval '[ $CODE = 0 ] && [ "$(nwrites)" = 1 ] && [ "$(pulls_head)" = "abhro:feat/a&b#c" ]'

echo "passed $pass, failed $fail"
[ $fail = 0 ]
