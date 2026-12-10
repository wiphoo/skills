#!/usr/bin/env python3
"""Persistent, lossless stack/restore archives for long coding sessions."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any


STACK_PROMPT = """You summarize a long coding-agent work log into durable working memory.

Original task:
{question}

Conversation or working context:
{conversation}

Output exactly one <memory>...</memory> block, with these sections in order:
## Knowledge state
- Files and symbols inspected, with exact paths and line references when available.
- Architecture, APIs, dependencies, and behavior established from evidence.
- Commands and tests run, including exact failures and results.
- Hypotheses tried, decisions made, and dead ends with reasons.
- Integration points, changed files, and risks.
- Open questions and TODOs.

## Thoughts
Distill the current reasoning direction and state one or two concrete next actions.

Be concise but preserve identifiers, error messages, commands, paths, symbols, and numbers verbatim. Separate observed facts from hypotheses. Do not invent missing details, do not solve an unanswered task, and do not include a preamble outside the memory block."""


RESTORE_PROMPT = """You retrieve exact information from an archived coding-agent work log.

Original task:
{question}

Prior stack summary:
{summary}

Archived raw context:
{conversation}

Recall request:
{query}

Return compact bullets only, grouped under whichever headings have content:
- **Relevant findings:** evidence answering the request.
- **Dead ends:** attempted approaches that failed and why.
- **Open / unresolved:** remaining uncertainty or next useful investigation.

Preserve exact file paths, symbols, line references, commands, error text, URLs, and identifiers. Do not invent facts, do not reveal unrelated material, and do not add a prose preamble."""


def now_utc() -> str:
    return dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat()


def safe_component(value: str, label: str) -> str:
    if not value or value in {".", ".."} or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]{0,127}", value):
        raise ValueError(f"{label} must contain only letters, numbers, '.', '_' or '-' and be at most 128 characters")
    return value


def archive_root() -> Path:
    return Path(os.environ.get("OPENCODE_STACK_ROOT", "~/.opencode/stacks")).expanduser()


def session_dir(session_id: str) -> Path:
    return archive_root() / safe_component(session_id, "session id")


def atomic_write_json(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    os.chmod(path.parent, 0o700)
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".tmp", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.chmod(temporary, 0o600)
        os.replace(temporary, path)
    except BaseException:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
        raise


def next_stack_id(directory: Path) -> int:
    ids = []
    for path in directory.glob("stack_*.json"):
        match = re.fullmatch(r"stack_(\d+)\.json", path.name)
        if match:
            ids.append(int(match.group(1)))
    return max(ids, default=0) + 1


def model_config(args: argparse.Namespace) -> tuple[str, str, str]:
    model = args.model or os.environ.get("OPENCODE_STACK_MODEL", "gpt-4o-mini")
    base_url = args.base_url or os.environ.get("OPENCODE_STACK_BASE_URL", "https://api.openai.com/v1")
    api_key = args.api_key or os.environ.get("OPENCODE_STACK_API_KEY") or os.environ.get("OPENAI_API_KEY", "")
    return model, base_url.rstrip("/"), api_key


def extract_content(response: dict[str, Any]) -> str:
    choices = response.get("choices")
    if not isinstance(choices, list) or not choices:
        raise RuntimeError("model response did not contain choices")
    content = choices[0].get("message", {}).get("content", "")
    if isinstance(content, str):
        return content.strip()
    if isinstance(content, list):
        return "\n".join(str(item.get("text", item)) for item in content).strip()
    raise RuntimeError("model response contained unsupported message content")


def call_model(prompt: str, args: argparse.Namespace) -> str:
    model, base_url, api_key = model_config(args)
    request_body = json.dumps(
        {
            "model": model,
            "messages": [
                {"role": "system", "content": "You are a precise coding-context memory service."},
                {"role": "user", "content": prompt},
            ],
            "temperature": 0.1,
        }
    ).encode("utf-8")
    headers = {"Content-Type": "application/json"}
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"
    request = urllib.request.Request(
        f"{base_url}/chat/completions", data=request_body, headers=headers, method="POST"
    )
    try:
        with urllib.request.urlopen(request, timeout=args.timeout) as response:
            decoded = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"memory model request failed ({error.code}): {detail[:500]}") from error
    except urllib.error.URLError as error:
        raise RuntimeError(f"memory model request failed: {error.reason}") from error
    return extract_content(decoded)


def offline_summary(conversation: str) -> str:
    lines = [line.strip() for line in conversation.splitlines() if line.strip()]
    excerpt = "\n".join(f"- {line[:300]}" for line in lines[:40])
    return f"<memory>\n## Knowledge state\n{excerpt or '- No non-empty context supplied.'}\n\n## Thoughts\n- Offline mode: review the archived context and continue from the next explicit TODO.\n</memory>"


def offline_restore(summary: str, conversation: str, query: str) -> str:
    terms = {term.lower() for term in re.findall(r"[A-Za-z0-9_./:-]{3,}", query)}
    lines = [line.strip() for line in (summary + "\n" + conversation).splitlines() if line.strip()]
    matches = [line for line in lines if any(term in line.lower() for term in terms)]
    if not matches:
        matches = lines[:10]
    return "\n".join(f"- {line[:500]}" for line in matches[:30]) or "- (nothing relevant in archive)"


def read_conversation(path: str) -> str:
    source = Path(path).expanduser()
    if not source.is_file():
        raise FileNotFoundError(f"conversation file not found: {source}")
    return source.read_text(encoding="utf-8", errors="replace")


def stack(args: argparse.Namespace) -> int:
    session_id = safe_component(args.session_id, "session id")
    directory = session_dir(session_id)
    stack_id = next_stack_id(directory)
    conversation = read_conversation(args.conversation_file)
    payload: dict[str, Any] = {
        "stack_id": stack_id,
        "session_id": session_id,
        "created_at": now_utc(),
        "source": str(Path(args.conversation_file).expanduser().resolve()),
        "summary": None,
        "conversation": conversation,
    }
    path = directory / f"stack_{stack_id}.json"
    atomic_write_json(path, payload)
    try:
        summary = offline_summary(conversation) if args.offline else call_model(
            STACK_PROMPT.format(question=args.question, conversation=conversation), args
        )
    except Exception as error:
        print(f"[stack_id: {stack_id}] archive saved but summary failed: {error}", file=sys.stderr)
        return 1
    payload["summary"] = summary
    atomic_write_json(path, payload)
    print(f"[stack_id: {stack_id}]\n{summary}")
    return 0


def restore(args: argparse.Namespace) -> int:
    session_id = safe_component(args.session_id, "session id")
    stack_id = safe_component(str(args.stack_id), "stack id")
    path = session_dir(session_id) / f"stack_{stack_id}.json"
    if not path.is_file():
        raise FileNotFoundError(f"stack archive not found: {path}")
    payload = json.loads(path.read_text(encoding="utf-8"))
    conversation = str(payload.get("conversation", ""))
    summary = str(payload.get("summary") or "")
    if args.offline:
        result = offline_restore(summary, conversation, args.query)
    else:
        result = call_model(
            RESTORE_PROMPT.format(
                question=args.question, summary=summary, conversation=conversation, query=args.query
            ),
            args,
        )
    print(f"[stack_id: {stack_id}]\n{result}")
    return 0


def list_stacks(args: argparse.Namespace) -> int:
    directory = session_dir(safe_component(args.session_id, "session id"))
    if not directory.is_dir():
        return 0
    for path in sorted(directory.glob("stack_*.json")):
        payload = json.loads(path.read_text(encoding="utf-8"))
        print(f"{payload['stack_id']}\t{payload.get('created_at', '')}\t{payload.get('source', '')}")
    return 0


def add_common_options(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--session-id", required=True, help="Stable archive namespace for this coding task")
    parser.add_argument("--question", default="", help="Original task or question for the memory model")
    parser.add_argument("--model", help="Cheaper model id; overrides OPENCODE_STACK_MODEL")
    parser.add_argument("--base-url", help="OpenAI-compatible API base URL")
    parser.add_argument("--api-key", help="API key; prefer OPENCODE_STACK_API_KEY")
    parser.add_argument("--timeout", type=float, default=60.0, help="Model request timeout in seconds")
    parser.add_argument("--offline", action="store_true", help="Do not call a model endpoint")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)

    stack_parser = subparsers.add_parser("stack", help="Archive and summarize a context file")
    add_common_options(stack_parser)
    stack_parser.add_argument("--conversation-file", required=True, help="Transcript or working-context file")
    stack_parser.set_defaults(handler=stack)

    restore_parser = subparsers.add_parser("restore", help="Recall information from a stack archive")
    add_common_options(restore_parser)
    restore_parser.add_argument("--stack-id", required=True, type=int)
    restore_parser.add_argument("--query", required=True)
    restore_parser.set_defaults(handler=restore)

    list_parser = subparsers.add_parser("list", help="List archives in a session")
    list_parser.add_argument("--session-id", required=True)
    list_parser.set_defaults(handler=list_stacks)
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    try:
        return args.handler(args)
    except (OSError, ValueError, json.JSONDecodeError, RuntimeError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
