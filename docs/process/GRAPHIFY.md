# Knowledge graph (graphify)

The graph lives in `graphify-out/` (`GRAPH_REPORT.md`, `graph.json`, `graph.html`; committed).
Use it first for architecture questions (`graphify query "..."`).

Update cadence, deliberately **not per PR** (extraction is the costliest routine step):
- **Weekly, or before an architecture question the graph can't answer:** `/graphify . --update` (incremental),
  committing `graphify-out/` on its own branch. Run `python tools/site/build.py --sync` first.
- **After big design/doc changes, at most monthly:** full `/graphify .` rebuild.
- Dispatch the semantic-extraction subagents with `model: "sonnet"`; extraction doesn't need Opus.
- Skip it for typo, tuning-only, or art-only changes.

**Gotcha:** graphify's detector does not recognise GDScript (`.gd`). After its detect step, append
`scripts/**/*.gd` to the *document* list and drop the sprite PNGs from *image*, or the game code is missing from the
graph. The no-LLM `graphify update .` only refreshes the Python tools.
