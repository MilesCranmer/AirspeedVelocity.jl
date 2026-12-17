#!/bin/bash
set -euo pipefail

repo="repos/$GITHUB_REPOSITORY"
max_result_kib=256
max_results=20
run=$(jq -c '.workflow_run | {id, event, head_sha, head_branch,
  head_repo: .head_repository.full_name, owner: .head_repository.owner.login}' "$GITHUB_EVENT_PATH")
if ! jq -e '.event == "pull_request" and .head_repo != null' <<< "$run" > /dev/null; then
  echo 'Skipping run without a pull request or head repository.'
  exit 0
fi

run_id=$(jq -r '.id' <<< "$run")
artifacts=$(gh api --paginate "$repo/actions/runs/$run_id/artifacts?per_page=100" |
  jq -r '.artifacts[] | select(.name | startswith("airspeedvelocity-results-"))
    | [.id, .expired, .size_in_bytes] | @tsv')
failed=0
ids=()
while read -r id expired size && [[ -n $id ]]; do
  if [[ $expired != false ]]; then
    echo "Skipping expired artifact $id."
  elif [[ ! $size =~ ^[0-9]+$ ]] || (( size > max_result_kib * 1024 )); then
    echo "::error::Artifact $id has no size or exceeds $max_result_kib KiB."
    failed=1
  elif (( ${#ids[@]} >= max_results )); then
    echo "::error::More than $max_results benchmark artifacts."
    failed=1
    break
  else
    ids+=("$id")
  fi
done <<< "$artifacts"
if (( ${#ids[@]} == 0 )); then
  echo 'No benchmark results to post.'
  exit "$failed"
fi

# GitHub leaves workflow_run.pull_requests empty for forks.
head=$(jq -r '(.owner + ":" + .head_branch) | @uri' <<< "$run")
prs=$(gh api --paginate "$repo/pulls?state=open&head=$head&per_page=100" |
  jq -r --argjson run "$run" --arg base "$GITHUB_REPOSITORY" '
    .[] | select(.state == "open" and .head.sha == $run.head_sha
      and .head.repo.full_name == $run.head_repo
      and .base.repo.full_name == $base) | .number')
if [[ -z $prs ]]; then
  echo 'No open pull request matches the benchmarked commit.'
  exit "$failed"
fi

prepare_comment() {
  local dir=$1 body=$1/body.md
  (ulimit -f "$max_result_kib" && unzip -nqq "$dir/results.zip" body.md -d "$dir") || return 1
  [[ ! -L $body && -f $body && $(wc -c < "$body") -le $((max_result_kib * 1024)) ]] || return 1
  jq -Rse '
    def truncate:
      "\n\nBenchmark results truncated." as $note
      | "\n</details>" as $close
      | (65536 - ($note | length)) as $room
      | .[:$room]
      | (indices("<details>") | length) as $openings
      | .[:([$room - $openings * ($close | length), 0] | max)]
      | ((indices("<details>") | length) - (indices("</details>") | length)) as $open
      | . + ($close * $open) + $note;
    select(split("\n")[0] | test("^## Benchmark Results \\(Julia v[^\\[\\]()@&`[:cntrl:]]+\\)$"))
    | split("&") | join("&amp;") | split("@") | join("@\u200b")
    | if length > 65536 then truncate else . end
    | {body: .}' "$body" > "$dir/comment.json"
}

work=$(mktemp -d "${RUNNER_TEMP:-/tmp}/airspeedvelocity.XXXXXX")
trap 'rm -rf "$work"' EXIT
for id in "${ids[@]}"; do
  dir=$(mktemp -d "$work/result.XXXXXX")
  if ! gh api "$repo/actions/artifacts/$id/zip" > "$dir/results.zip"; then
    echo "::error::Failed to download benchmark artifact $id."
    failed=1
    continue
  fi
  if ! prepare_comment "$dir" > /dev/null 2>&1; then
    echo "::error::Invalid benchmark results in artifact $id."
    failed=1
    continue
  fi

  while IFS= read -r pr; do
    comment=$(gh api --paginate "$repo/issues/$pr/comments?per_page=100" |
      jq -sr --slurpfile new "$dir/comment.json" '
        ($new[0].body | split("\n")[0]) as $header
        | first(.[][] | select(.user.login == "github-actions[bot]"
            and (.body | split("\n")[0] | rtrimstr("\r")) == $header) | .id)')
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
      echo "Pull request #$pr closed or its head changed. Skipping."
      continue
    fi
    gh api -X "$method" "$endpoint" --input - --silent < "$dir/comment.json"
  done <<< "$prs"
done
exit "$failed"
