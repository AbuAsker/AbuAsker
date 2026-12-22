#!/usr/bin/env bash
# Writes the live GitHub numbers into hero.svg.
# shortcut: counts stars on the first 100 repos, paginate if there are ever more
set -euo pipefail
user="${1:-AbuAsker}"

read -r repos stars contributions followers < <(gh api graphql -f login="$user" -f query='
query($login: String!) {
  user(login: $login) {
    followers { totalCount }
    repositories(ownerAffiliations: OWNER, privacy: PUBLIC, first: 100) {
      totalCount
      nodes { stargazerCount }
    }
    contributionsCollection { contributionCalendar { totalContributions } }
  }
}' --jq '.data.user | [
  .repositories.totalCount,
  ([.repositories.nodes[].stargazerCount] | add // 0),
  .contributionsCollection.contributionCalendar.totalContributions,
  .followers.totalCount] | join(" ")')

for id in repos stars contributions followers; do
  value="${!id}"
  [[ "$value" =~ ^[0-9]+$ ]] || { echo "bad value for $id: '$value'" >&2; exit 1; }
  grep -q "id=\"$id\"" hero.svg || { echo "hero.svg has no #$id" >&2; exit 1; }
  sed -i -E "s|(<text id=\"$id\"[^>]*>)[^<]*|\1$value|" hero.svg
  echo "$id=$value"
done
