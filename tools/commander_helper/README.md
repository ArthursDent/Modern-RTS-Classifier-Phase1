# Commander helper

Lets an AI model command red in headless commander matches
([enemy-commander.md](../../planning/enemy-commander.md), slice 3). Godot posts
red's observation, legal orders and the results of its last orders to this local
server; the model replies with structured orders; Godot validates, executes and
records them. Replays use the recorded orders and never call the model.

## Keys (environment only, never in the repository)

- `OPENROUTER_API_KEY`: OpenRouter, model `anthropic/claude-haiku-5.5`. Tried first.
- `ANTHROPIC_API_KEY`: Anthropic's own API, model `claude-haiku-5-5`, through the
  `anthropic` Python package (`py -m pip install anthropic`). Used when no OpenRouter
  key is set, or for the rest of the run once OpenRouter reports its credits are
  used up (HTTP 402).

To set a key for your Windows account (new terminals pick it up):

```
setx OPENROUTER_API_KEY "sk-or-..."
```

Optional: `COMMANDER_EFFORT` (default `medium`), `COMMANDER_OPENROUTER_MODEL`,
`COMMANDER_ANTHROPIC_MODEL`.

## Run

To spectate the real matchup, use `PlayRealModelDuel.cmd` from the repository root,
or `py tools/commander_helper/launch_duel.py --real --budget 3`. This pins red to
`anthropic/claude-haiku-5.5` and blue to `openai/gpt-5.4-mini` through OpenRouter.
The $3 total local guard is split equally. Each helper permits at most 200 outbound
attempts, 4096 output tokens and 60000 request-body bytes per call, using low
reasoning effort. Provider model/key/catalogue checks make no model calls.
`--real --budget 3 --prepare-only` checks both live helper identities and limits
without opening the game or making model calls. `--smoke-test` remains mock-only.

Before sending each capped request, the helper reserves a conservative cost using
UTF-8 body size plus token overhead, a 2x completion allowance, verified maximum
prompt/completion/cache-write prices and a 25% margin. It also sends provider price
ceilings. A successful reported cost replaces that reservation; missing usage and
network failures retain it. Capped HTTP requests are not retried invisibly. JSON
repair attempts are separately counted and charged. Unexpected pricing stops new
requests. Reservations and attempts are written before sending and restored if a
helper restarts with the same ledger. This is a local conservative guard, not an
account-level billing cap; provider-side limits are unchanged.

Both limits and paid logs are under the run directory identified by
`outputs/current-real-duel.json`. A limit pauses the battle and is shown explicitly;
no alternate model or script takes over. Pausing permits existing replies to finish,
but does not schedule more requests. Closing the game stops its own helpers.
Restarting the test inside the game shares the existing helper allowance; a new
launcher invocation creates a new run and allowance.

The original headless workflow is also available:

```
py tools/commander_helper/helper.py            # leave running; prints each call's tokens and cost
godot --headless --path . --script res://tools/commander_match.gd -- provider=external personality=free seeds=1 limit=900
godot --headless --path . --script res://tools/commander_match.gd -- replay=<match id>
```

`personality` is `free` (the model chooses), `rush`, `turtle` or `balanced` (a style
brief added to the prompt). `--backend mock` answers without a model (tests).

Files: `helper.py` (server, prompt, backends), `primer.md` (the rules the model reads).
The model also gets its own notes and its last five decisions at every call.

Measured 2026-11-14: Claude Haiku 5.5 through OpenRouter, about 5 s and $0.001 per
decision; a 180 s match (36 decisions) cost $0.033.
