---
name: stack-and-restore-reference
description: Reference notes for the stack-and-restore skill.
---
# Stack And Restore Reference

## Runtime configuration

| Variable | Default | Purpose |
| --- | --- | --- |
| `OPENCODE_STACK_ROOT` | `~/.opencode/stacks` | Persistent archive root |
| `OPENCODE_STACK_MODEL` | `gpt-4o-mini` | Summarizer/querier model |
| `OPENCODE_STACK_BASE_URL` | `https://api.openai.com/v1` | OpenAI-compatible API base |
| `OPENCODE_STACK_API_KEY` | `OPENAI_API_KEY` | API credential |

The endpoint must implement `POST /chat/completions` and return an OpenAI-compatible response. A local proxy can be used by setting the base URL and API key accordingly.

## Prompt contract

The summarizer is asked to emit one `<memory>` block containing:

- **Knowledge state:** files and symbols inspected, architecture facts, commands and tests, hypotheses, dead ends, decisions, and unresolved questions.
- **Thoughts:** the current reasoning direction and one or two concrete next actions.

The querier is asked to return compact bullets grouped as relevant findings, dead ends, and open/unresolved items. It must preserve exact paths, symbols, line numbers, commands, error text, URLs, and identifiers when present.

The prompts deliberately forbid inventing facts and distinguish observed evidence from hypotheses. They are coding-specific rather than copied from the paper's web-research benchmark prompts.

## Archive format

Each session is a directory:

```text
~/.opencode/stacks/<session-id>/
  stack_1.json
  stack_2.json
```

Each JSON archive contains `stack_id`, `session_id`, UTC `created_at`, source metadata, the raw `conversation`, and the generated `summary`. Writes use a temporary file and atomic rename. Directories are mode `0700`; archives are mode `0600`.

## Security

Archives are intentionally lossless and may contain tool output, source code, paths, and credentials accidentally printed by commands. Inspect or redact the source transcript before stacking when it may contain secrets. Do not place the archive directory in a repository or sync it to a public location.

## Limitation

The utility cannot alter OpenCode's hidden active transcript by itself. It archives the transcript or working-context file supplied by the agent and complements, rather than replaces, OpenCode's built-in compaction. A future plugin can expose the same operations as native tools using the session API.
