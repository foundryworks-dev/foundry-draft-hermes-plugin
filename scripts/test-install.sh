#!/usr/bin/env bash
# What /foundry-start needs from the installers (#701), checked against the
# real scripts in throwaway HERMES_HOMEs:
#   - the foundry-start skill is installed (both installers name skills one by
#     one, so a new skill is easy to leave out);
#   - the credential helper is installed with the lease code beside it;
#   - with no key exported, the config carries NO key: a placeholder would be
#     passed literally by Hermes and beat the signed-in agent;
#   - an exported key is still written, as the override for CI / cron;
#   - uninstall removes what install added.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

pass=0
fail=0
ok()   { printf '  ok   %s\n' "$1"; pass=$((pass+1)); }
bad()  { printf '  FAIL %s\n' "$1"; fail=$((fail+1)); }
check(){ if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (want '$3', got '$2')"; fi; }
has()  { if [ -e "$2" ]; then ok "$1"; else bad "$1"; fi; }

install_into() { # install_into <hermes-home> [env assignments...]
  local h="$1"; shift
  mkdir -p "$h"
  env -u FOUNDRY_API_KEY -u DRAFT_API_KEY -u FOUNDRY_API_URL -u DRAFT_API_URL \
    "$@" HERMES_HOME="$h" bash "$REPO/scripts/install.sh" >/dev/null 2>&1
}

# --- 1. no key exported -------------------------------------------------------
H="$WORK/h1"
install_into "$H"
has "skill foundry-start installed" "$H/skills/foundry-start/SKILL.md"
has "skill foundry-agents (alias) installed" "$H/skills/foundry-agents/SKILL.md"
has "credential helper installed" "$H/scripts/foundry-registry.js"
has "lease code installed beside it" "$H/scripts/foundry-lease.js"
check "both servers registered" "$(grep -cE '^  (foundry|draft):$' "$H/config.yaml" || true)" "2"
check "no key written" "$(grep -c 'FOUNDRY_API_KEY' "$H/config.yaml" || true)" "0"
check "no placeholder written" "$(grep -c 'REPLACE_WITH_YOUR_KEY' "$H/config.yaml" || true)" "0"
if python3 -c 'import yaml' 2>/dev/null; then
  if python3 -c 'import sys,yaml; c=yaml.safe_load(open(sys.argv[1])); assert set(c["mcp_servers"])>={"foundry","draft"}' "$H/config.yaml"; then
    ok "config.yaml parses, with both servers"
  else
    bad "config.yaml parses, with both servers"
  fi
fi
rc=0
out="$(env -u FOUNDRY_API_KEY -u DRAFT_API_KEY FOUNDRY_HOME="$WORK/no-foundry" node "$H/scripts/foundry-registry.js" resolve 2>&1)" || rc=$?
check "installed resolve runs, exits 4 with no credential" "$rc" "4"
case "$out" in
  *'/foundry-start'*) ok "resolve names /foundry-start" ;;
  *) bad "resolve names /foundry-start (got: $out)" ;;
esac

# --- 2. a key exported: still written, as the override -----------------------
H="$WORK/h2"
install_into "$H" FOUNDRY_API_KEY=fdrk_test_override
check "exported key written for both servers" \
  "$(grep -c 'FOUNDRY_API_KEY: "fdrk_test_override"' "$H/config.yaml" || true)" "2"
if python3 -c 'import yaml' 2>/dev/null; then
  if python3 -c 'import sys,yaml; c=yaml.safe_load(open(sys.argv[1])); assert c["mcp_servers"]["foundry"]["env"]["FOUNDRY_API_KEY"]=="fdrk_test_override"' "$H/config.yaml"; then
    ok "key lands under mcp_servers.foundry.env"
  else
    bad "key lands under mcp_servers.foundry.env"
  fi
fi

# --- 3. uninstall removes what install added ----------------------------------
H="$WORK/h1"
HERMES_HOME="$H" FOUNDRY_HERMES_INSTALL_DIR="$WORK/root" sh "$REPO/install-hermes.sh" --uninstall >/dev/null 2>&1
for f in skills/foundry-start skills/foundry-agents scripts/foundry-registry.js scripts/foundry-lease.js; do
  if [ -e "$H/$f" ]; then bad "uninstall removes $f"; else ok "uninstall removes $f"; fi
done

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
