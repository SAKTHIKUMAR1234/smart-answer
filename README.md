# Smart Answer

High-signal, low-noise replies for your AI coding agent — plus **C3 orchestration** for Telegram-originated work.

Both features run from one `UserPromptSubmit` hook that fires on every prompt:

1. **Smart Answer style** — every reply is shaped answer-first, minimal words, plain language, human-memorable.
2. **C3 orchestration** — when a request arrives via **C3/Telegram**, the agent does *not* grind it out inline. It spawns a **background sub-agent** loaded with the skills that match the request, and the main thread only orchestrates + monitors.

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
- **C3 orchestration:** send an instruction from Telegram via C3. That turn *additionally* receives the `[C3 orchestration mode — this request arrived via C3/Telegram]` directive, and the agent spawns a background sub-agent instead of doing the work inline.

Test the script directly — base directive only, exit 0:

```
echo '{"user_prompt":"hello"}' | ./hooks/smart-answer.sh
```

Test the C3 branch — base directive **and** the C3 orchestration block:

```
echo '{"user_prompt":"<channel source=\"plugin:c3:c3\">do X</channel>"}' | ./hooks/smart-answer.sh
```

---

## How it works

- One `UserPromptSubmit` hook: `hooks/hooks.json` → `hooks/smart-answer.sh`, wired portably via `${CLAUDE_PLUGIN_ROOT}`.
- The script reads stdin, **always** emits the 6-line Smart Answer directive, and **additionally** emits the C3 orchestration directive only when the raw payload contains the C3 channel marker `source="plugin:c3:c3"`. That marker's presence already proves C3 is installed and this turn came from C3 — no separate install check needed.
- Fail-safe by design: empty or malformed stdin never errors; the hook always exits 0, so it can never block a prompt.

---

## License

MIT © sakthi. See [LICENSE](LICENSE).
