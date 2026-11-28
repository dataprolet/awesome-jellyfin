#!/bin/bash

### https://github.com/orgs/awesome-jellyfin/discussions/778

set -x
# set -eou pipefail

source .env
README="README.md"

if ! [[ -f $README ]]; then
  echo "README.md nicht gefundenen. Beende.."
  exit 1
fi

cp -n README.md README.md.bak

cat $README | grep github.com | sed 's/.*(//g' | sed 's/).*//g' | grep github | sed 's|https://github.com/||g' > domains.txt
domains=$(cat domains.txt)
cp domains.txt domains.txt.bak

table="table.md"
table_final="table-final.md"

for repo in ${domains[@]}; do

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


  if [[ $stars == "null" ]] && [[ -z $commit_date ]]; then
    echo $repo >> failed.txt
    continue
  fi

  original_line=$(grep "README.md" -e "$repo")
  new_line="$original_line (⭐ $stars, ⏰ $commit_date)"

  escaped=$(printf '%s\n' "$original_line" | sed 's/[][\/.^$*|]/\\&/g')

  sed -i "s|$escaped|$new_line|g" "$README"
  sed -i "|$repo|d" domains.txt && echo "Gelöscht"

done
