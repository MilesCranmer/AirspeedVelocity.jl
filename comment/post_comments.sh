#!/bin/bash
set -euo pipefail

repo="repos/$GITHUB_REPOSITORY"
max_result_kib=256
run=$(jq -c '.workflow_run' "$GITHUB_EVENT_PATH")
if ! jq -e '.event == "pull_request" and .head_repository != null' <<< "$run" > /dev/null; then
  echo 'Skipping run without a pull request or head repository.'
  exit 0
fi

run_id=$(jq -r '.id' <<< "$run")
ids=$(gh api --paginate "$repo/actions/runs/$run_id/artifacts?per_page=100" |
  jq -r '.artifacts[] | select(.name | startswith("airspeedvelocity-results-")) | .id')
if [[ -z $ids ]]; then
  echo 'No benchmark results to post.'
  exit 0
fi

# GitHub leaves workflow_run.pull_requests empty for forks.
head=$(jq -r '(.head_repository.owner.login + ":" + .head_branch) | @uri' <<< "$run")
pr=$(gh api --paginate "$repo/pulls?state=open&head=$head&per_page=100" |
  jq -sr --argjson run "$run" --arg base "$GITHUB_REPOSITORY" '
    [.[][] | select(.state == "open" and .head.sha == $run.head_sha
      and .head.repo.full_name == $run.head_repository.full_name
      and .base.repo.full_name == $base)] | select(length == 1) | .[0].number')
if [[ -z $pr ]]; then
  echo 'No unique open pull request matches the benchmarked commit.'
  exit 0
fi

prepare_comment() {
  local dir=$1 body=$1/body.md
  (ulimit -f "$max_result_kib" && unzip -nqq "$dir/results.zip" body.md -d "$dir") || return 1
  [[ ! -L $body && -f $body && $(wc -c < "$body") -le $((max_result_kib * 1024)) ]] || return 1
  jq -Rse '
    select(split("\n")[0] | test("^## Benchmark Results \\(Julia v[^\\[\\]()@`[:space:]]+\\)$"))
    | gsub("@(?=[[:alnum:]])"; "@\u200b")
    | "\n\nBenchmark results truncated." as $note
    | if length > 65536 then .[:65536 - ($note | length)] + $note else . end
    | {body: .}' "$body" > "$dir/comment.json"
}

work=$(mktemp -d "${RUNNER_TEMP:-/tmp}/airspeedvelocity.XXXXXX")
trap 'rm -rf "$work"' EXIT
failed=0
while IFS= read -r id; do
  dir=$(mktemp -d "$work/result.XXXXXX")
  gh api "$repo/actions/artifacts/$id/zip" > "$dir/results.zip"
  if ! prepare_comment "$dir" > /dev/null 2>&1; then
    echo "::error::Invalid benchmark results in artifact $id."
    failed=1
    continue
  fi

  comment=$(gh api --paginate "$repo/issues/$pr/comments?per_page=100" |
    jq -sr --slurpfile new "$dir/comment.json" '
      ($new[0].body | split("\n")[0]) as $header
      | first(.[][] | select(.user.login == "github-actions[bot]"
          and (.body | split("\n")[0]) == $header) | .id)')
  if [[ -n $comment ]]; then
    method=PATCH
    endpoint="$repo/issues/comments/$comment"
  else
    method=POST
    endpoint="$repo/issues/$pr/comments"
  fi

  current=$(gh api "$repo/pulls/$pr" | jq -r --argjson run "$run" '
    .state == "open" and .head.sha == $run.head_sha')
  if [[ $current != true ]]; then
    echo 'The pull request closed or its head changed. Skipping remaining results.'
    break
  fi
  gh api -X "$method" "$endpoint" --input - --silent < "$dir/comment.json"
done <<< "$ids"
exit "$failed"
