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
