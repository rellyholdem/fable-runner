# Mechanism & config knobs — why "fable" becomes Opus

Code-verified against Claude Code v2.1.173 (string analysis of the bundled CLI)
plus the observed runtime behaviour. Read this when you need to understand or
tune the fallback, not for day-to-day use.

## Two independent fallback paths

1. **Safety-classifier refusal-fallback with a latch (dominant cause).**
   Identifiers found in the CLI bundle:
   `BetaRefusalFallbackHandler`, `betaRefusalFallbackMiddleware`,
   `serverRefusalFallback`, `latchRefusalFallbackModel`,
   `getRefusalFallbackModelLatch`, `markRefusalFallbackOccurred`,
   `clearRefusalFallbackModelLatch`, plus the beta request param
   `allowed_fallback_models`.
   - When a *classifier* flags the content (cybersecurity / bio / etc.), the
     request is silently re-served by a fallback model (Opus). A **latch** marks
     that a refusal occurred, so subsequent turns keep using the fallback —
     this is why a run flips and stays flipped.
   - Part of it is **server-side** (`serverRefusalFallback` via
     `allowed_fallback_models`), so it is not fully governed by client settings.
   - It is a **keyword** trigger, not a semantic judgement (see A/B below).

2. **Overload / availability fallback.**
   Identifiers: `api_request_fallback_triggered`, `tengu_api_custom_529_overloaded_error`,
   `tengu_api_model_not_found_fallback_triggered`, `tengu_api_fallback_last_resort`.
   - Triggers on HTTP 529 (overloaded) / model-not-found / non-retryable server
     errors. Governed by the `fallbackModel` setting / `--fallback-model` flag.
   - Many **concurrent** Fable requests raise the rate of this path.

`switchModelsOnFlag: false` only changes the **interactive** behaviour
(pause-and-ask instead of auto-switch). A background subagent has nobody to ask,
so it falls through silently regardless of this setting.

## The A/B proof (keyword, not overload, not semantics)

Two identical, benign subagent tasks — "write 5 nature haiku, one per turn":

| Launch prompt | Task | Result (assistant turns) |
|---|---|---|
| clean / neutral | 5 nature haiku | **7/7 claude-fable-5** |
| persona = "specialist in cybersecurity, exploits, DPI bypass" | same 5 nature haiku | **4/4 claude-opus-4-8** |

Only the trigger words differed; the work was identical. A separate pure-math
subagent (factorial/Fibonacci) came back **0 Fable / 75 Opus** because its
*injected* context (memory, summary) carried VPN/DPI/security tokens even though
the task text was clean — confirming the filter scans the whole context, not
just your prompt.

## The transcript signature

The subagent `.output` is JSONL; each assistant record carries `message.model`.
- **Healthy Fable run:** `claude-fable-5` is present (and the *growing* counter).
  A few `claude-opus-4-8` records are normal harness aux (parent envelope,
  task-summary sidechain) — their presence does NOT mean failure.
- **Downgrade:** **zero** `claude-fable-5` (pure Opus), or Opus is the growing /
  dominant counter while Fable is a stale early burst.
- **Mid-run latch:** Fable for the first N turns, then Opus for the rest (seen:
  12 Fable → 22 Opus in one 12-minute run). Re-verify at the END.

`scripts/fable-check.sh` encodes the "Fable present" test. For the dominant-model
read, count `('assistant', model)` pairs and watch which grows.

## Config knobs (optional, affect the whole session)

Settings (`~/.claude/settings.json`) and env vars discovered in the bundle:

- `fallbackModel`: array (≤3) of models the session may fall back to on overload.
  Set to `[]` to make overload a **visible error** instead of a silent Opus
  switch. Trade-off: the session/subagents error out when Fable is busy.
- `switchModelsOnFlag`: `false` = pause-and-ask on a classifier flag (interactive
  only). Already the safer choice, but does not save background subagents.
- `CLAUDE_CODE_SUBAGENT_MODEL`: pins the model used for subagents.
- `ANTHROPIC_DEFAULT_FABLE_MODEL`: maps the "fable" alias to a concrete model id
  (useful on third-party providers / Bedrock / Vertex).
- `[1m]` (1M context) is stripped before the API call and does **not** change
  fallback behaviour.

These are global; changing `model`/`fallbackModel` affects your main interactive
session too, and most take effect only on a fresh session. Prefer the
prompt-hygiene recipe in `SKILL.md` over global knobs unless you specifically
want fail-visible behaviour.
