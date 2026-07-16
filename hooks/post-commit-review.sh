#!/bin/bash
# PostToolUse hook: after a real git commit, ask the agent to spawn a CHEAP background
# subagent that reviews the whole branch (all changes vs the base) against the rules.
#
# Token budget is the reason this was disabled before, so this version is frugal:
#   - opt-out with AUTO_CODE_REVIEW_ON_COMMIT=0 (no need to disable the whole plugin)
#   - skips noise commits (merges, automatic version bumps, --amend)
#   - reviews the branch diff, loads only the matching domain rules
#   - runs on a cheap model in the background so it never blocks the user

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
RULES_DIR="$SCRIPT_DIR/../skills/code-reviewer"

# Opt-out switch — lighter than disabling the plugin (which also drops the safety guard).
case "${AUTO_CODE_REVIEW_ON_COMMIT:-1}" in
  0|false|no|off) exit 0 ;;
esac

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

# Only react to a real commit, and never to --amend (re-reviews the same work).
if ! echo "$COMMAND" | grep -qE 'git\s+commit'; then
  exit 0
fi
if echo "$COMMAND" | grep -qE 'git\s+commit\b.*--amend'; then
  exit 0
fi

# Skip commits that carry nothing worth reviewing (cheap, no tokens spent):
# merge commits (2+ parents) and automatic version bumps.
PARENTS=$(git rev-list --parents -n 1 HEAD 2>/dev/null | wc -w | tr -d ' ')
if [ "${PARENTS:-0}" -gt 2 ]; then
  exit 0
fi
SUBJECT=$(git log -1 --pretty=%s 2>/dev/null)
if echo "$SUBJECT" | grep -qiE 'automatic version increase|bump version|version bump'; then
  exit 0
fi

# Review the whole branch: everything since it forked from the default branch.
# Fall back to the last commit if the branch has no discernible base (e.g. on the
# default branch itself, or no remote).
BASE=$(git merge-base HEAD origin/HEAD 2>/dev/null \
  || git merge-base HEAD origin/main 2>/dev/null \
  || git merge-base HEAD origin/master 2>/dev/null)
if [ -n "$BASE" ] && [ "$BASE" != "$(git rev-parse HEAD 2>/dev/null)" ]; then
  DIFF_RANGE="${BASE} HEAD"
else
  DIFF_RANGE="HEAD~1 HEAD"
fi

read -r -d '' CONTEXT <<ENDCONTEXT
POST-COMMIT REVIEW: A commit was just made. Spawn ONE background subagent (Agent tool with run_in_background: true, subagent_type: "general-purpose", model: "haiku") to review the whole branch, then keep working without waiting. Instruct the subagent to:
1. Run \`git diff ${DIFF_RANGE} --name-only\` to list changed files, then \`git diff ${DIFF_RANGE}\` for the changes (this is the full branch diff vs its base, not just the last commit).
2. Load ONLY the rules it needs to keep tokens low: always ${RULES_DIR}/REVIEW-RULES-COMMON.md; add ${RULES_DIR}/REVIEW-RULES-FRONTEND.md only if a .tsx/.jsx or components/stores/hooks file changed; add ${RULES_DIR}/REVIEW-RULES-BACKEND.md only if a backend .ts (services/dal/model/routes/schema) file changed. Do NOT load rule files for domains the branch does not touch.
3. Apply the loaded rules to the changed lines only and return a short findings list (CRITICAL and WARNING first; skip INFO unless nothing else). If there are no findings, return one line saying the branch is clean.
When the subagent finishes, surface its findings to the user concisely.
ENDCONTEXT
jq -n --arg ctx "$CONTEXT" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
exit 0
