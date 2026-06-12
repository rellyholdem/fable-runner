#!/usr/bin/env bash
# fable-check.sh — verify a background fable subagent: model + liveness + journal.
# Usage: fable-check.sh <agent-output-file.jsonl> [journal-file]
#
# WHY: Agent-tool `model: fable` SILENTLY downgrades to Opus when the launch
# prompt carries sensitive/cyber lexicon (reverse, bypass, exploit, inject,
# FBA-seal, vulnerability...). The harness routes such prompts to the default
# model. ALWAYS verify the transcript's "model" field before trusting work as
# "fable". This script greps only that field — it never dumps the transcript
# (which would overflow the orchestrator's context).
set -u
f="${1:-}"; j="${2:-}"
if [ -z "$f" ] || [ ! -f "$f" ]; then
  echo "VERDICT=NO_FILE"; echo "usage: fable-check.sh <agent-output-file> [journal]"; exit 0
fi
models="$(grep -oE '"model":"[^"]*"' "$f" 2>/dev/null | sort | uniq -c)"
fable=$(grep -oE '"model":"claude-fable-5"' "$f" 2>/dev/null | wc -l)
other=$(grep -oE '"model":"claude-(opus|sonnet|haiku)[^"]*"' "$f" 2>/dev/null | wc -l)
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
  elif [ "$other" -gt 0 ]; then
    echo "VERDICT=WRONG_MODEL  (downgrade — kill + relaunch with cleaner neutral prompt)"
  else
    echo "VERDICT=UNKNOWN"
  fi
fi
now=$(date +%s); mt=$(stat -c %Y "$f" 2>/dev/null || echo "$now")
echo "=== transcript mtime age: $((now-mt))s (large age + not 'completed' may mean hung) ==="
if [ -n "$j" ] && [ -f "$j" ]; then
  echo "=== journal tail (last 30 lines): $j ==="
  tail -n 30 "$j"
fi
