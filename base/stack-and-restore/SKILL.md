---
name: stack-and-restore
description: Preserve and recall long coding-session context losslessly with persistent stack and restore archives. Use when a coding task has accumulated large tool output, repeated exploration, debugging dead ends, or an imminent context compaction.
---

# Stack And Restore

Use this skill for long-running coding work where useful reasoning is at risk of being compacted away. It implements the ACM paper's short-term/long-term memory pattern: the active conversation is working memory, while stack archives are persistent long-term memory.

## Quick start

Set a stable session id and prepare a transcript or working-context file. Redact secrets before archiving.

```bash
export OPENCODE_STACK_SESSION="project-task"
python "$HOME/.agents/skills/stack-and-restore/scripts/context_manager.py" \
  stack --session-id "$OPENCODE_STACK_SESSION" \
  --conversation-file /path/to/context.md
```

The command returns `[stack_id: N]` and a coding-focused summary. Raw input is retained under `~/.opencode/stacks/`.

## Workflow

1. Stack when the task has accumulated redundant tool output, repeated searches, failed approaches, or a coherent phase has ended. Do not wait for the context limit.
2. Include file paths, symbols, line references, commands, test results, hypotheses, dead ends, decisions, and the concrete next action in the input file.
3. Treat the returned summary as working memory. After stacking, use OpenCode's normal compaction flow if the active context needs to shrink.
4. Restore before revisiting an older approach or fact that is no longer in the active context:

```bash
python "$HOME/.agents/skills/stack-and-restore/scripts/context_manager.py" \
  restore --session-id "$OPENCODE_STACK_SESSION" \
  --stack-id 1 \
  --query "What did we learn about the failing parser test and which files changed?"
```

5. Continue from the restore result; do not assume the archive's summary is complete when exact code or output matters.

## Decision rules

- **Stack:** context pressure, noisy outputs, looping investigation, or a completed implementation phase.
- **Restore:** an archived file, command result, hypothesis, or decision is needed to make the next change.
- **Neither:** the current context is small and the next action is clear.

## Configuration

The utility uses an OpenAI-compatible endpoint for the cheaper model. Set `OPENCODE_STACK_MODEL`, `OPENCODE_STACK_BASE_URL`, and `OPENCODE_STACK_API_KEY`; `OPENAI_API_KEY` is accepted as a fallback. The default model is `gpt-4o-mini`. Use `--offline` for local smoke tests or when no model endpoint is available.

See [REFERENCE.md](REFERENCE.md) for the prompt contract, archive format, and security notes.
