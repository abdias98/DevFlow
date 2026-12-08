#!/usr/bin/env python3
"""Token use of a DevFlow run, per phase, from a Claude Code transcript.

Usage: devflow-eval tokens <transcript.jsonl> [--price IN,CW5,CW1H,CR,OUT]
                           [--price-model MODEL=IN,CW5,CW1H,CR,OUT[@THRESHOLD:IN,CW5,CW1H,CR,OUT]]...
                           [--split standalone] [--json]

Claude Code only: it reads the session JSONL Claude Code writes under
~/.claude/projects/<project>/<session>.jsonl and the subagent transcripts in
<session>/subagents/. Other editors keep no such record.

A phase starts at the `devflow-ctl config set phase N` (or `phase set N`) call
the Orchestrator makes — also when the CLI is called through a variable; everything before the first one is phase "0". A
subagent counts in the phase during which it started. Usage is read from each
API response (`message.usage`), counted once per response id.

--split standalone cuts a standalone-agent session (devflow-feature) instead,
since standalone agents never set a phase. A segment starts at the first
devflow-ctl call that matches it and lasts until the next segment's call:

  0-open              session start
  1-understand        `init` (Step 0; questions and Understanding Summary)
  1.5-critical-friend `artifacts check context` (end of Step 1)
  2-plan              `config set rigor` (Step 2, once the Critical Friend
                      gate is resolved; a gate call can be refused, so it
                      does not mark the boundary)
  5-implement         `gate set plan_approval approved`
  8-close             `artifacts check feature` (report, Reviewer, closing)

--price takes USD per million tokens for: base input, 5-minute cache write,
1-hour cache write, cache read, output — copy them from the provider's pricing
page for the model the run used. Without it, only token counts are printed.

--price-model prices each response by the model it records (`message.model`),
so a run that mixes models — Opus in the main thread, Haiku in the subagents —
is priced right (F172). MODEL matches the recorded id exactly or as a prefix
(`claude-haiku-5-5` matches `claude-haiku-5-5-20261001`; the longest match
wins). An optional `@THRESHOLD:` vector applies to a response whose prompt
(input + cache writes + cache reads) is over THRESHOLD tokens — Claude Haiku
5.5 prices prompts over 100,000 tokens higher. A response from a model with no
price is an error, never a silent zero. --price, when also given, prices any
model --price-model does not name. Prices are passed, never built in: they
change; copy them from the provider's pricing page.

Exit: 0 = report printed; 2 = usage error or unreadable transcript.
"""
import glob
import json
import os
import re
import sys

# The CLI is often called through a variable ($CTL config set phase 2), so the
# phase pattern is matched anywhere in a command that mentions devflow-ctl.
PHASE_RE = re.compile(r"(?:\bconfig\s+set\s+phase|\bphase\s+set)\s+(\d+(?:\.\d+)?)")
SPLITS = {
    "standalone": [
        (re.compile(r"\binit\b.*--mode"), "1-understand"),
        (re.compile(r"\bartifacts\s+check\s+context\b"), "1.5-critical-friend"),
        (re.compile(r"\bconfig\s+set\s+rigor\b"), "2-plan"),
        (re.compile(r"\bgate\s+set\s+plan_approval\s+approved\b"), "5-implement"),
        (re.compile(r"\bartifacts\s+check\s+feature\b"), "8-close"),
    ],
}
FIELDS = ("calls", "input", "cache_write_5m", "cache_write_1h", "cache_read", "output")


def die(msg):
    sys.stderr.write("[devflow-eval] ERROR: %s\n" % msg)
    sys.exit(2)


def read_jsonl(path):
    rows = []
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                rows.append(json.loads(line))
            except ValueError:
                continue
    return rows


def responses(rows):
    """One (timestamp, usage, tool_uses) per API response id, in order."""
    seen = {}
    order = []
    for i, d in enumerate(rows):
        if d.get("type") != "assistant":
            continue
        m = d.get("message") or {}
        rid = m.get("id") or ("line-%d" % i)
        content = m.get("content") if isinstance(m.get("content"), list) else []
        tools = [c for c in content if isinstance(c, dict) and c.get("type") == "tool_use"]
        if rid not in seen:
            seen[rid] = {"ts": d.get("timestamp", ""), "usage": m.get("usage") or {}, "tools": [],
                         "model": m.get("model") or ""}
            order.append(rid)
        seen[rid]["usage"] = m.get("usage") or seen[rid]["usage"]
        seen[rid]["tools"].extend(tools)
    return [seen[r] for r in order]


def split_usage(u):
    cw = u.get("cache_creation_input_tokens", 0) or 0
    detail = u.get("cache_creation") or {}
    cw1h = detail.get("ephemeral_1h_input_tokens", 0) or 0
    cw5m = detail.get("ephemeral_5m_input_tokens", cw - cw1h) or 0
    return {
        "input": u.get("input_tokens", 0) or 0,
        "cache_write_5m": cw5m,
        "cache_write_1h": cw1h,
        "cache_read": u.get("cache_read_input_tokens", 0) or 0,
        "output": u.get("output_tokens", 0) or 0,
    }


def prompt_size(u):
    s = split_usage(u)
    return s["input"] + s["cache_write_5m"] + s["cache_write_1h"] + s["cache_read"]


def empty():
    acc = {k: 0 for k in FIELDS}
    acc["cost"] = 0.0
    acc["models"] = {}
    return acc


def vector_cost(s, price):
    p_in, p_cw5, p_cw1h, p_cr, p_out = price
    return (s["input"] * p_in + s["cache_write_5m"] * p_cw5 + s["cache_write_1h"] * p_cw1h
            + s["cache_read"] * p_cr + s["output"] * p_out) / 1e6


class Pricer:
    """Prices one response: by its model (--price-model), else --price."""

    def __init__(self, default, by_model):
        self.default = default
        self.by_model = by_model  # {prefix: (vector, threshold or None, vector over)}

    def enabled(self):
        return self.default is not None or bool(self.by_model)

    def response_cost(self, model, usage):
        s = split_usage(usage)
        if not any(s.values()):
            return 0.0
        match = max((k for k in self.by_model if model == k or model.startswith(k)), key=len, default=None)
        if match is not None:
            base, threshold, over = self.by_model[match]
            vec = over if threshold is not None and prompt_size(usage) > threshold else base
            return vector_cost(s, vec)
        if self.default is not None:
            return vector_cost(s, self.default)
        die("no price for model '%s' — add --price-model %s=IN,CW5,CW1H,CR,OUT (or --price for every model)"
            % (model or "?", model or "MODEL"))


def add(acc, resp, pricer):
    usage = resp["usage"]
    acc["calls"] += 1
    for k, v in split_usage(usage).items():
        acc[k] += v
    model = resp.get("model") or "unknown"
    if model != "<synthetic>":
        acc["models"][model] = acc["models"].get(model, 0) + 1
    if pricer.enabled():
        acc["cost"] += pricer.response_cost(model, usage)


def parse_vector(text, flag):
    try:
        v = [float(x) for x in text.split(",")]
    except ValueError:
        die("%s values must be numbers (USD per million tokens)" % flag)
    if len(v) != 5:
        die("%s needs five values: IN,CW5,CW1H,CR,OUT" % flag)
    return v


def parse_price_model(arg):
    if "=" not in arg:
        die("--price-model needs MODEL=IN,CW5,CW1H,CR,OUT[@THRESHOLD:IN,CW5,CW1H,CR,OUT]")
    model, spec = arg.split("=", 1)
    if not model:
        die("--price-model needs a model id before '='")
    threshold, over = None, None
    if "@" in spec:
        spec, tier = spec.split("@", 1)
        if ":" not in tier:
            die("--price-model tier needs @THRESHOLD:IN,CW5,CW1H,CR,OUT")
        t, ov = tier.split(":", 1)
        try:
            threshold = int(t)
        except ValueError:
            die("--price-model threshold must be a whole number of tokens")
        over = parse_vector(ov, "--price-model")
    return model, (parse_vector(spec, "--price-model"), threshold, over)


def merge(dst, src):
    for k in FIELDS:
        dst[k] += src[k]
    dst["cost"] += src["cost"]
    for m, n in src["models"].items():
        dst["models"][m] = dst["models"].get(m, 0) + n


def phase_of(ts, markers, start="0"):
    current = start
    for mts, ph in markers:
        if ts and mts and ts >= mts:
            current = ph
    return current


def main(argv):
    path, price, as_json, split = None, None, False, None
    by_model = {}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--price":
            if i + 1 >= len(argv):
                die("--price needs IN,CW5,CW1H,CR,OUT")
            price = parse_vector(argv[i + 1], "--price")
            i += 2
        elif a == "--price-model":
            if i + 1 >= len(argv):
                die("--price-model needs MODEL=IN,CW5,CW1H,CR,OUT[@THRESHOLD:IN,CW5,CW1H,CR,OUT]")
            model, entry = parse_price_model(argv[i + 1])
            by_model[model] = entry
            i += 2
        elif a == "--split":
            if i + 1 >= len(argv) or argv[i + 1] not in SPLITS:
                die("--split takes one of: %s" % ", ".join(sorted(SPLITS)))
            split = argv[i + 1]
            i += 2
        elif a == "--json":
            as_json = True
            i += 1
        elif a.startswith("-"):
            die("unknown option '%s'" % a)
        else:
            path = a
            i += 1
    if not path:
        die("usage: devflow-eval tokens <transcript.jsonl> [--price IN,CW5,CW1H,CR,OUT] [--price-model MODEL=...]... [--split standalone] [--json]")
    pricer = Pricer(price, by_model)
    priced = pricer.enabled()
    if not os.path.isfile(path):
        die("transcript not found: %s" % path)

    main_resp = responses(read_jsonl(path))
    if not main_resp:
        die("no assistant responses in %s — is it a Claude Code session transcript?" % path)

    markers = []
    seen_segments = set()
    for r in main_resp:
        for t in r["tools"]:
            cmd = (t.get("input") or {}).get("command") or ""
            if "devflow-ctl" not in cmd and "CTL" not in cmd:
                continue
            if split:
                # A segment starts at its first matching call; repeats (a
                # re-run check after a revision) do not move the boundary.
                for rx, label in SPLITS[split]:
                    if label not in seen_segments and rx.search(cmd):
                        seen_segments.add(label)
                        markers.append((r["ts"], label))
                continue
            for ph in PHASE_RE.findall(cmd):
                ph = ph[:-2] if ph.endswith(".0") else ph
                markers.append((r["ts"], ph))

    start = "0-open" if split else "0"
    phases = {}
    order = []

    def bucket(ph):
        if ph not in phases:
            phases[ph] = {"main": empty(), "sub": empty(), "subagents": 0, "sub_max_tools": 0,
                          "ctx_first": None, "ctx_last": None}
            order.append(ph)
        return phases[ph]

    for r in main_resp:
        b = bucket(phase_of(r["ts"], markers, start))
        add(b["main"], r, pricer)
        size = prompt_size(r["usage"])
        if b["ctx_first"] is None:
            b["ctx_first"] = size
        b["ctx_last"] = size

    sub_dir = os.path.join(os.path.splitext(path)[0], "subagents")
    for sp in sorted(glob.glob(os.path.join(sub_dir, "*.jsonl"))):
        resp = responses(read_jsonl(sp))
        if not resp:
            continue
        b = bucket(phase_of(resp[0]["ts"], markers, start))
        b["subagents"] += 1
        tools = 0
        for r in resp:
            add(b["sub"], r, pricer)
            tools += len(r["tools"])
        b["sub_max_tools"] = max(b["sub_max_tools"], tools)

    def key(ph):
        try:
            return float(ph.split("-", 1)[0])
        except ValueError:
            return 0.0
    order.sort(key=key)

    def public(acc):
        return {k: acc[k] for k in FIELDS}

    total = {"main": empty(), "sub": empty()}
    rows = []
    for ph in order:
        b = phases[ph]
        for side in ("main", "sub"):
            merge(total[side], b[side])
        row = {
            "phase": ph,
            "main": public(b["main"]),
            "subagents": b["subagents"],
            "subagent_tokens": public(b["sub"]),
            "subagent_max_tool_calls": b["sub_max_tools"],
            "main_context_growth": (b["ctx_last"] or 0) - (b["ctx_first"] or 0),
        }
        if priced:
            row["cost_main"] = round(b["main"]["cost"], 4)
            row["cost_subagents"] = round(b["sub"]["cost"], 4)
        rows.append(row)

    def majority(models):
        return max(sorted(models), key=lambda m: models[m]) if models else None

    models = {"main": total["main"]["models"], "subagents": total["sub"]["models"],
              "main_model": majority(total["main"]["models"])}
    if as_json:
        out = {"transcript": path, "phases": rows, "models": models,
               "total": {"main": public(total["main"]), "subagents": public(total["sub"])}}
        if priced:
            out["total"]["cost"] = round(total["main"]["cost"] + total["sub"]["cost"], 4)
        print(json.dumps(out, indent=2))
        return 0

    head = "| Phase | Calls | Cache write | Cache read | Output | Context growth | Subagents | Subagent tokens | Max subagent tool calls |"
    sep = "|:-----:|------:|------------:|-----------:|-------:|---------------:|----------:|----------------:|------------------------:|"
    if priced:
        head += " Cost (USD) |"
        sep += "-----------:|"
    print("Token use per DevFlow phase — %s" % os.path.basename(path))
    print()
    print(head)
    print(sep)
    for row in rows:
        m, s = row["main"], row["subagent_tokens"]
        sub_total = sum(s[k] for k in FIELDS if k != "calls")
        line = "| %s | %d | %d | %d | %d | %d | %d | %d | %d |" % (
            row["phase"], m["calls"], m["cache_write_5m"] + m["cache_write_1h"], m["cache_read"],
            m["output"], row["main_context_growth"], row["subagents"], sub_total,
            row["subagent_max_tool_calls"])
        if priced:
            line += " %.2f |" % (row["cost_main"] + row["cost_subagents"])
        print(line)
    print()
    print("Models: main %s; subagents %s" % (
        ", ".join("%s ×%d" % (m, n) for m, n in sorted(total["main"]["models"].items())) or "—",
        ", ".join("%s ×%d" % (m, n) for m, n in sorted(total["sub"]["models"].items())) or "—"))
    if priced:
        print()
        print("Total cost: %.2f USD" % (total["main"]["cost"] + total["sub"]["cost"]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
