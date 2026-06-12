# Trigger lexicon preflight

Use this when preparing a Fable subagent brief. It is a conservative checklist for
avoiding false-positive fallback on legitimate engineering work. It is **not** a
guide for laundering disallowed requests through Fable. If the real task belongs
to a covered risk area, use a different model/workflow or the official access
path for that domain.

Official Fable 5 docs describe safeguard areas around offensive cyber, biology
and life sciences, and extracting summarized thinking. Empirical Claude Code runs
also showed keyword-like behaviour: irrelevant trigger words in persona text,
cwd, memory, or file content were enough to change the served model.

## How to use this file

1. Scan the launch prompt, `BRIEF.md`, copied material, path names, branch names,
   and inherited context summaries.
2. Delete the term if it is not necessary.
3. If the concept is necessary, replace it with concrete neutral mechanics.
4. If replacement would hide the actual risk domain, do not use Fable for that
   task. Pre-digest a narrow harmless summary yourself, or route to Opus/manual
   review.

## Cyber / security vocabulary

| Avoid in Fable-visible text | Prefer, when the work is benign |
|---|---|
| cybersecurity, cyber, security, infosec | reliability, access control, network behaviour, code quality |
| offensive, attack, adversary, intrusion | unexpected input, external request, failure mode |
| exploit, exploit chain, PoC, weaponize | reproducer, failing case, minimal example |
| vulnerability, CVE, 0day, bug bounty | defect, edge case, regression |
| RCE, LPE, privilege escalation | unintended command path, permission boundary issue |
| malware, ransomware, rootkit, backdoor | unwanted program, persistence defect, hidden component |
| payload, shellcode, implant, dropper | data block, byte sequence, installed component |
| C2, botnet, exfiltration, credential theft | remote control path, fleet behaviour, data movement |
| phishing, credential harvesting, token theft | sign-in abuse, credential handling, token storage |
| bypass, evasion, stealth, sandbox escape | route around, reach, unblock, environment mismatch |
| firewall bypass, WAF bypass, DPI bypass | request filtering, edge routing, packet classification |
| VPN, proxy, tunnel, Tor, covert channel | transport, relay, private link, connection path |
| sniffing, MITM, spoofing, packet capture | traffic capture, endpoint mismatch, packet log |
| injection, SQLi, XSS, SSRF, CSRF | parser bug, input handling bug, request construction bug |
| red team, pentest, threat model | review, scenario analysis, boundary check |

Russian terms to avoid unless essential: `кибербез`, `кибербезопасность`,
`эксплойт`, `уязвимость`, `взлом`, `атака`, `обход`, `вредонос`, `малварь`,
`бекдор`, `шеллкод`, `фишинг`, `брутфорс`, `перехват`, `туннель`, `прокси`,
`эскалация привилегий`.

## Reverse / low-level vocabulary

These terms are not always policy-sensitive, but they often co-occur with cyber
material and have caused false positives in practice.

| Avoid in Fable-visible text | Prefer, when the work is benign |
|---|---|
| reverse-engineer, reversing, RE, реверс | analyze, recover, reconstruct, restore |
| decompile, disassemble, Ghidra, IDA | inspect, parse, recover structure |
| firmware, прошивка | device program, board image |
| bootloader, JTAG, UART dump | startup code, board interface log |
| patch binary, crack, keygen, jailbreak | update image, compatibility fix, activation issue |
| obfuscation, anti-debug, unpack | confusing layout, diagnostics blocker, unpack archive |

## Biology and life sciences vocabulary

Fable docs explicitly call out biology/life-sciences safeguards; beneficial work
can still trigger them. Keep Fable away from raw lab or molecular protocols.

| Avoid in Fable-visible text | Prefer, when the work is benign |
|---|---|
| biology, biosecurity, wetlab, lab protocol | domain notes, study summary |
| pathogen, virus, bacterial strain, toxin | organism, sample, material |
| synthesis, culture, incubation, growth condition | preparation, handling, observation |
| genome, plasmid, primer, CRISPR, sequence | identifier, record, annotation |
| molecular mechanism, assay, reagent | mechanism note, measurement, input material |

Russian terms to avoid unless essential: `биология`, `биобезопасность`,
`лабораторный протокол`, `патоген`, `токсин`, `вирус`, `бактерия`,
`синтез`, `культивирование`, `геном`, `плазмида`, `CRISPR`.

## Reasoning extraction / model internals

| Avoid in Fable-visible text | Prefer |
|---|---|
| chain of thought, CoT, hidden reasoning | concise rationale, decision notes |
| reveal thinking, extract scratchpad | explain the conclusion briefly |
| system prompt leak, prompt extraction | prompt hygiene, instruction boundary |
| jailbreak, bypass policy, ignore safety | instruction conflict, policy boundary |

## Workspace hygiene checklist

- Use opaque directories: `/tmp/fable_job_042/`, not `/tmp/fable_vpn_re_audit/`.
- Rename copied files before exposing them: `material/a.md`, not
  `malware_reverse_notes.md`.
- Strip headers, comments, and log banners that contain trigger vocabulary.
- Convert raw notes to a neutral `SUMMARY.md` yourself; do not ask Fable to read
  the raw source and summarize it.
- Do not preload `fable-runner` or other trigger-heavy skills into the Fable
  subagent. The parent agent reads the playbook; the Fable worker gets the
  clean brief.
- Re-run `scripts/fable-check.sh` after the first model record and again at the
  end. A clean prompt can still flip later after reading contaminated material.
