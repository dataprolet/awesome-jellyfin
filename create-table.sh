#!/bin/bash

### https://github.com/orgs/awesome-jellyfin/discussions/778

set -x
set -eou pipefail

source .env
README="README.md"

if ! [[ -f $README ]]; then
  exit 1
fi

domains=($(cat $README | grep github.com | sed 's/.*(//g' | sed 's/).*//g' | grep github | sed 's|https://github.com/||g'))

table="table.md"
table_final="table-final.md"

for repo in ${domains[@]}; do

  if [[ -f $table ]] && grep -q $table -e $repo; then
    continue
  else

    if ! stars=$(curl -s -L \
      -H "Accept: application/vnd.github+json" \
      -H "Authorization: Bearer $TOKEN" \
      -H "X-GitHub-Api-Version: 2026-03-10" \
      https://api.github.com/repos/$repo/stargazers/count \
      | jq -r '.count'); then
      echo "Abrufen der Stars für $repo fehlgeschlagen. Starte neu!"
      continue
    fi

    if ! commit_date=$(curl -s -L \
      -H "Accept: application/vnd.github+json" \
      -H "Authorization: Bearer $TOKEN" \
      -H "X-GitHub-Api-Version: 2026-03-10" \
     "https://api.github.com/repos/$repo/commits?per_page=1" \
      | jq -r '.[0].commit.committer.date'); then
      echo "Abrufen der Commits für $repo fehlgeschlagen. Starte neu!"
       continue
    fi
  fi

  echo "| https://github.com/${repo} | $stars | $commit_date |" >> $table

  original_line=$(grep "README.md" -e "$repo")
  new_line="$original_line (⭐ $stars, ⏰ $commit_date)"

  sed -i 's|$original_line|$new_line|g' $README

done

echo "| Repo | Stars | Last commit |" > $table_final
echo "|----------|----------|----------|" >> $table_final
cat $table >> $table_final
