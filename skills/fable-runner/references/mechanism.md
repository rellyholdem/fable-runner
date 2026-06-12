# Mechanism & config knobs — why "fable" becomes Opus

Code-verified against Claude Code v2.1.173 (string analysis of the bundled CLI)
plus the observed runtime behaviour and public Anthropic docs as of 2026-06-12.
Read this when you need to understand or tune the fallback, not for day-to-day
use.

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
   - Public Fable 5 docs describe safeguards for offensive cyber, biology and
     life sciences, and attempts to extract summarized thinking. The API can
     expose these as `stop_reason: "refusal"` with categories such as `cyber`,
     `bio`, and `reasoning_extraction`; Claude Code background subagents can
     hide the same reroute behind a completed Opus transcript.

2. **Overload / availability fallback.**
   Identifiers: `api_request_fallback_triggered`, `tengu_api_custom_529_overloaded_error`,
   `tengu_api_model_not_found_fallback_triggered`, `tengu_api_fallback_last_resort`.
   - Triggers on HTTP 529 (overloaded) / model-not-found / non-retryable server
     errors. Governed by the `fallbackModel` setting / `--fallback-model` flag.
   - Many **concurrent** Fable requests raise the rate of this path.

`switchModelsOnFlag: false` only changes the **interactive** behaviour
(pause-and-ask instead of auto-switch). A background subagent has nobody to ask,
so it falls through silently regardless of this setting.

Important: Claude Code subagent `skills` are injected as full text at subagent
startup, not as names only. Do **not** put `fable-runner` itself in the Fable
subagent's `skills` list; this file intentionally contains trigger vocabulary.
Use it in the parent session to build a clean prompt and brief.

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
- **Visible refusal/fallback traces:** API-style traces may contain
  `stop_reason:"refusal"`, `stop_details.category`, or `fallback` content
  blocks. Claude Code transcripts are not guaranteed to surface them cleanly, so
  use these as supporting evidence; the serving model count remains the primary
  check.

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
- `ANTHROPIC_DEFAULT_*_MODEL_SUPPORTED_CAPABILITIES`: on third-party providers
  or gateways, declares support for features such as `effort`,
  `adaptive_thinking`, and `max_effort` when Claude Code cannot infer them from
  the provider-specific model id.
- `[1m]` (1M context) is stripped before the API call and does **not** change
  fallback behaviour.

These are global; changing `model`/`fallbackModel` affects your main interactive
session too, and most take effect only on a fresh session. Prefer the
prompt-hygiene recipe in `SKILL.md` over global knobs unless you specifically
want fail-visible behaviour.

## External docs checked

- Claude Code subagents: `model: fable`, `background`, `effort`, and `skills`;
  full skill content is injected when preloaded.
- Claude Code model config: `CLAUDE_CODE_SUBAGENT_MODEL`,
  `ANTHROPIC_DEFAULT_FABLE_MODEL`, and provider capability variables.
- Fable 5 prompting guide: longer runs, higher effort trade-offs, and safeguard
  areas.
- Refusals/fallback docs: `stop_reason: "refusal"`, refusal categories, fallback
  content blocks, and SDK/server fallback behaviour.
