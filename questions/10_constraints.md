# Constraints (optional)

Ask:

> Any hard constraints the optimizer must respect? Examples:
>
> - "Don't change which model is used."
> - "Latency must stay under 500ms."
> - "Don't modify files in `/etc/`."
> - "Each iteration must finish within 10 minutes."
>
> Leave blank if none. These are passed to the optimization subagent as rules it cannot violate, and the main agent will reject any proposed change that breaks them.

Action:

- Store under `## Constraints` in `tmp/answers.md` as a bullet list. Empty list if user skipped.
