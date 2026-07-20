# Smart Answer

High-signal, low-noise replies for your AI coding agent — plus a **Brain Router** that turns the main session into a manager, plus **C3 orchestration** for Telegram-originated work.

All three features run from one `UserPromptSubmit` hook that fires on every prompt:

1. **Smart Answer style** *(every prompt)* — every reply is shaped answer-first, minimal words, plain language, human-memorable.
2. **Brain Router** *(every prompt)* — the main session is the **manager only**: it understands the ask, dispatches a **background sub-agent**, tracks it to done, and relays. It never does substantive work itself (trivial one-liner lookups are exempt). Each sub-agent's model is picked by task type via the Agent tool's `model` parameter, and finished work goes through a **reviewer → fixer quality loop** (capped at 2 iterations). See [Brain Router](#brain-router) below.
3. **C3 orchestration** *(C3/Telegram prompts only)* — when a request arrives via **C3/Telegram**, the agent does *not* grind it out inline. It spawns a **background sub-agent** loaded with the skills that match the request, and the main thread only orchestrates + monitors.

---

## Brain Router

Emitted on **every** prompt, right after the Smart Answer directive. It makes the main session an orchestrator, not a worker:

- **Manager only.** The main session understands the ask, dispatches a sub-agent, tracks whether the job is finished, and relays the result. It never does the substantive work itself. Trivial one-liner lookups/replies are exempt.
- **Background + parallel.** Sub-agents run in the background whenever the user isn't blocked on the answer; prefer parallel workers and keep the main thread responsive — speed is a feature.
- **Model by task type** (Agent tool `model`, valid values `fable | opus | sonnet | haiku`):

  | Task | Model | Why |
  |------|-------|-----|
  | Architecture, system design, specs/plans, code review, RCA / judgment-heavy analysis | `fable` | Best judgment — worth the cost here and **only** here |
  | Writing code from a plan/spec, mechanical implementation, refactors, test writing | `opus` | Strong coder, faster/cheaper than Fable |
  | Web/internet search, fetching refs/docs, quick research, summarizing sources | `sonnet` | Fast — **never** use Fable for research (too slow, too costly) |
  | Bulk repo reading / "read every file → MD summary" grunt digestion | `sonnet` | A small model suffices |
  | No rule matches | *(omit `model`)* | Inherit the session model |

- **Quality loop.** When a worker finishes substantive work, the manager dispatches a **reviewer** on a *different* model than the worker (worker `opus` → reviewer `fable`; worker `sonnet` → reviewer `opus`/`fable`). If the verdict is negative, it dispatches a **fixer** on the worker's model class with the reviewer's findings attached, then re-reviews. The loop is **capped at 2 iterations**; after the cap, remaining findings are surfaced to the user instead of looping.

---

## Install

> **Paste-safe — run these one at a time, separately.** Each command below is its own block: copy one, send it, then copy the next. Do **not** paste multiple lines at once.

### Claude Code — easy path

Add the marketplace:

```
/plugin marketplace add SAKTHIKUMAR1234/smart-answer
```

Install the plugin:

```
/plugin install smart-answer@smart-answer
```

Then restart Claude Code so the hook loads.

> Claude **desktop app** has no `/plugin` command — install from the UI instead: Customize → the **+** by personal plugins → Create plugin and add marketplace → Add from repository → enter the repo URL.

### Claude Code — manual settings.json (fallback)

If the slash commands aren't available, add these to `~/.claude/settings.json` and restart. If the keys already exist, **merge** these entries in (don't overwrite your other plugins/marketplaces):

```json
{
  "extraKnownMarketplaces": {
    "smart-answer": {
      "source": {
        "source": "github",
        "repo": "SAKTHIKUMAR1234/smart-answer"
      }
    }
  },
  "enabledPlugins": {
    "smart-answer@smart-answer": true
  }
}
```

### Codex

Add the marketplace:

```
codex plugin marketplace add SAKTHIKUMAR1234/smart-answer
```

Then start Codex, open `/plugins` and install **smart-answer**, open `/hooks` and trust its `UserPromptSubmit` hook, and start a new thread.

### Any other agent — manual hook wiring

The plugin is just one dependency-free hook script, so any agent with a "before each user turn" / `UserPromptSubmit`-equivalent hook can run it:

- **Script:** `hooks/smart-answer.sh` (from this repo).
- **Contract:** it receives the prompt-submit payload as **JSON on stdin** (the user's text is in the `user_prompt` field) and prints the directive(s) to **stdout** to be prepended to the model's context. It always exits 0.
- **Wire it** as your agent's user-prompt-submit hook, with the command pointing at the absolute path of `smart-answer.sh`. Make it executable first:

```
chmod +x hooks/smart-answer.sh
```

No C3? You still get Smart Answer style on every prompt — the C3 block only fires when a C3/Telegram channel marker is present in the prompt.

---

## Verify it's working

- **Smart Answer:** on your next prompt the agent's context receives the `[Smart Answer mode]` directive, so replies become answer-first and terse. In Claude Code, `/hooks` lists the loaded `UserPromptSubmit` hook.
- **Brain Router:** every prompt *also* receives the `[Brain Router mode — applies to EVERY prompt]` directive, so the main session dispatches model-matched background sub-agents instead of doing the work itself.
- **C3 orchestration:** send an instruction from Telegram via C3. That turn *additionally* receives the `[C3 orchestration mode — this request arrived via C3/Telegram]` directive, and the agent spawns a background sub-agent instead of doing the work inline.

Test the script directly — Smart Answer **and** Brain Router blocks, exit 0:

```
echo '{"user_prompt":"hello"}' | ./hooks/smart-answer.sh
```

Test the C3 branch — Smart Answer, Brain Router, **and** the C3 orchestration block:

```
echo '{"user_prompt":"<channel source=\"plugin:c3:c3\">do X</channel>"}' | ./hooks/smart-answer.sh
```

---

## How it works

- One `UserPromptSubmit` hook: `hooks/hooks.json` → `hooks/smart-answer.sh`, wired portably via `${CLAUDE_PLUGIN_ROOT}`.
- The script reads stdin, **always** emits the Smart Answer directive **and** the Brain Router directive, and **additionally** emits the C3 orchestration directive only when the raw payload contains the C3 channel marker `source="plugin:c3:c3"`. That marker's presence already proves C3 is installed and this turn came from C3 — no separate install check needed.
- All three blocks are pure static `stdout` text — no network, no computation — so prompt latency is unaffected.
- Fail-safe by design: empty or malformed stdin never errors; the hook always exits 0, so it can never block a prompt.

---

## License

MIT © sakthi. See [LICENSE](LICENSE).
