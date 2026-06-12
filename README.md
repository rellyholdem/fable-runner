<h1 align="center">🜂 fable-runner</h1>

<p align="center">
  <strong>A Claude Code skill and verifier for running Fable 5 as a background subagent without blindly trusting the harness.</strong>
</p>

<p align="center">
  <a href="https://github.com/rellyholdem/fable-runner/blob/main/LICENSE"><img alt="MIT License" src="https://img.shields.io/github/license/rellyholdem/fable-runner?style=for-the-badge"></a>
  <a href="https://github.com/rellyholdem/fable-runner/tree/main/skills/fable-runner"><img alt="Claude Code skill" src="https://img.shields.io/badge/Claude%20Code-skill-111827?style=for-the-badge"></a>
  <a href="https://github.com/rellyholdem/fable-runner/blob/main/.claude-plugin/plugin.json"><img alt="Claude Code plugin" src="https://img.shields.io/badge/plugin-ready-6d28d9?style=for-the-badge"></a>
  <a href="https://github.com/rellyholdem/fable-runner/blob/main/skills/fable-runner/scripts/fable-check.sh"><img alt="model verifier" src="https://img.shields.io/badge/verifier-fable--check.sh-0f766e?style=for-the-badge"></a>
</p>

`fable-runner` is a small, battle-tested playbook for delegating hard work to
Fable 5 (`claude-fable-5`) from Claude Code: keep the prompt clean, launch the
subagent in a way that finishes, and verify from the transcript which model
actually did the work.

## Why this exists

"Use the stronger model" is not enough. In real Claude Code background subagents,
`model: fable` can quietly behave like something else, and the UI will not warn
you. The failure modes are practical:

> [!IMPORTANT]
> Disabling automatic model switching in Claude Code `/config` only protects the
> interactive CLI path. A background Fable subagent has no human to ask, so the
> same fallback can still happen silently.

| Failure mode | What happens | What this repo gives you |
|---|---|---|
| Silent fallback | A keyword classifier can route the run to Opus and latch there. | A neutral launch recipe plus a transcript verifier. |
| False hang | Fable can be silent for 5-15 minutes while still working. | Liveness checks based on transcript growth and journaling. |
| Mid-run flip | A run can begin on Fable and later continue on Opus. | Start and end checks, with guidance for relaunching cleanly. |
| Giant-task stall | One huge reasoning turn can freeze progress. | Decomposition templates that make Fable write incrementally. |

The result is not a wrapper binary or a model proxy. It is the missing operating
procedure for using a slow, powerful background model and knowing whether you got
the model you asked for.

## Quick start

Install it as a Claude Code marketplace plugin:

```text
/plugin marketplace add https://github.com/rellyholdem/fable-runner.git
/plugin install fable-runner@rellyholdem-skills
```

Or install the skill manually:

```bash
git clone https://github.com/rellyholdem/fable-runner.git
cp -r fable-runner/skills/fable-runner ~/.claude/skills/
```

Use it whenever you spawn a background subagent with `model: "fable"` or when a
heavy task needs the Fable model specifically.

Do not preload `fable-runner` into the Fable subagent itself. The parent session
uses this skill to prepare a clean launch; the worker should see only the neutral
prompt and sanitized brief.

## The 60-second protocol

1. **Neutralize the words.** The filter is keyword-based, not semantic, and it
   reads everything the subagent sees: prompt, brief, files, paths, injected
   context. Strip trigger lexicon and use plain engineering language. Start with
   [`trigger-lexicon.md`](skills/fable-runner/references/trigger-lexicon.md).
2. **Launch from a clean brief.** Put the real task in a `BRIEF.md` inside a
   dedicated temporary folder. Keep the actual spawn prompt short and sterile.
3. **Journal from the start.** Require the subagent to append progress after
   every step, so slow work is observable and recoverable.
4. **Verify the model twice.** Run `fable-check.sh` near the start and again at
   the end. A few Opus aux records are normal; zero Fable records is not.
5. **Split large work.** Fable completes bounded shards better than one enormous
   all-in-one audit. Make it write one item at a time.
6. **Verify the output yourself.** Treat Fable findings as leads until checked
   against code, tests, diffs, logs, or other ground truth.

Full playbook: [`skills/fable-runner/SKILL.md`](skills/fable-runner/SKILL.md)

## Verifier

```bash
skills/fable-runner/scripts/fable-check.sh <agent-output.jsonl> [journal.md]
```

Typical verdicts:

```text
VERDICT=OK_FABLE       # Fable model records are present
VERDICT=WRONG_MODEL    # no Fable records; relaunch with cleaner context
VERDICT=NO_MODEL_YET   # transcript exists, but no model field has appeared yet
```

The verifier only greps the transcript's `model` fields. It does not dump the
subagent transcript into your main context. It also reports narrow
`stop_reason: "refusal"`, refusal category, and fallback block counters when
those fields appear in the transcript.

## What's inside

```text
fable-runner/
├── .claude-plugin/
│   ├── plugin.json          # Claude Code plugin manifest
│   └── marketplace.json     # one-plugin marketplace manifest
└── skills/fable-runner/
    ├── SKILL.md             # the full operating procedure
    ├── scripts/
    │   └── fable-check.sh   # transcript model verifier
    └── references/
        ├── mechanism.md     # fallback mechanism, config knobs, A/B proof
        ├── trigger-lexicon.md # expanded preflight vocabulary and replacements
        └── templates.md     # launch prompts, briefs, decomposition templates
```

## Evidence

This was distilled from real Fable subagent runs, not documentation guesses. The
keyword fallback was isolated with a controlled A/B: two identical harmless tasks
produced different models when only trigger wording changed. The fallback
mechanism was then checked against the Claude Code CLI bundle, and the slowness,
mid-run latch, and decomposition pattern were validated by watching actual
background runs.

See [`references/mechanism.md`](skills/fable-runner/references/mechanism.md) for
the detailed notes.

## License

[MIT](LICENSE). Unofficial community tooling; not affiliated with Anthropic.
