#!/usr/bin/env bash
# fable-check.sh — verify a background fable subagent: model + fallback signals + liveness.
# Usage: fable-check.sh <agent-output-file.jsonl> [journal-file]
#
# WHY: Agent-tool `model: fable` SILENTLY downgrades to Opus when the launch
# prompt/context carries safeguard-triggering lexicon. ALWAYS verify the
# transcript before trusting work as "fable". This script greps only narrow JSON
# fields; it never dumps the transcript into the orchestrator's context.
set -u
f="${1:-}"; j="${2:-}"
if [ -z "$f" ] || [ ! -f "$f" ]; then
  echo "VERDICT=NO_FILE"; echo "usage: fable-check.sh <agent-output-file> [journal]"; exit 0
fi
models="$(grep -oE '"model"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" 2>/dev/null | sort | uniq -c)"
fable=$(grep -oE '"model"[[:space:]]*:[[:space:]]*"[^"]*claude-fable-5[^"]*"' "$f" 2>/dev/null | wc -l)
other=$(grep -oE '"model"[[:space:]]*:[[:space:]]*"[^"]*claude-(opus|sonnet|haiku)[^"]*"' "$f" 2>/dev/null | wc -l)
refusals=$(grep -oE '"stop_reason"[[:space:]]*:[[:space:]]*"refusal"' "$f" 2>/dev/null | wc -l)
fallbacks=$(grep -oE '"type"[[:space:]]*:[[:space:]]*"fallback"|\"fallback\"[[:space:]]*:' "$f" 2>/dev/null | wc -l)
categories="$(grep -oE '"category"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" 2>/dev/null | sort | uniq -c)"
echo "=== model fields ==="
# NOTE: a HEALTHY fable run legitimately shows SOME opus records too — those are
# harness aux (parent-envelope echo, task-summary sidechain), NOT the agent's
# own turns. The downgrade-failure signature is the TOTAL ABSENCE of
# claude-fable-5 (the killed agents showed pure opus, 0 fable). So the test is
# "fable PRESENT", not "opus absent".
if [ -z "$models" ]; then
  echo "(none yet — agent still warming up)"; echo "VERDICT=NO_MODEL_YET"
else
  echo "$models"; echo "(fable=$fable  aux-other=$other)"
  if [ "$fable" -gt 0 ]; then
    echo "VERDICT=OK_FABLE"
    if [ "$other" -gt "$fable" ]; then
      echo "WARNING=OTHER_MODEL_DOMINANT  (re-check active/growing assistant records)"
    fi
  elif [ "$other" -gt 0 ]; then
    echo "VERDICT=WRONG_MODEL  (downgrade — kill + relaunch with cleaner neutral prompt)"
  else
    echo "VERDICT=UNKNOWN"
  fi
fi
echo "=== refusal/fallback signals ==="
echo "refusal_stop_reasons=$refusals  fallback_blocks=$fallbacks"
if [ -n "$categories" ]; then
  echo "$categories"
else
  echo "(no stop_details.category fields found)"
fi
now=$(date +%s); mt=$(stat -c %Y "$f" 2>/dev/null || echo "$now")
echo "=== transcript mtime age: $((now-mt))s (large age + not 'completed' may mean hung) ==="
if [ -n "$j" ] && [ -f "$j" ]; then
  echo "=== journal tail (last 30 lines): $j ==="
  tail -n 30 "$j"
fi
