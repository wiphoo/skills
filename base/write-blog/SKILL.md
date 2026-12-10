---
name: write-blog
description: Write and edit blog posts in the wiphoo.dev site style — bilingual (Thai/English), technical how-to guides. Use when writing a new blog post, rephrasing/editing a draft for clarity and conciseness, or adapting content to match the site's conventions (frontmatter, footnotes, code blocks, post structure).
---

# Write Blog

## Quick Start

1. Read `.ai/blog_rules.md` for footnote/reference rules.
2. Analyze the draft against the style guide below.
3. Rewrite as a single complete Markdown file — no commentary, no HTML.
4. Write the file to `src/content/blog/{yyyy}/{mm}/{filename}.md` using two-digit month (e.g., `2026/06/` for June).

## File Naming

Derive the filename directly from the frontmatter `title`. Apply APA-style title case, replace spaces with underscores, preserve hyphens inside canonical product names (`cloud-init`, `IPv6-Only`, `Full-Text`, `S3-Compatible`), and append `.md`.

Write the file under `src/content/blog/{year}/{month}/` using two-digit zero-padded month (e.g., `src/content/blog/2026/06/My_Post.md` for a June 2026 post).

Capitalize content words; lowercase articles (`a`, `an`, `the`), short prepositions (≤4 letters: `on`, `in`, `at`, `of`, `for`, `to`, `into`, `with`), and coordinating conjunctions (`and`, `or`, `but`, `nor`). Capitalize longer prepositions (>4 letters: `Using`, `Over`, `Behind`, `Between`, `Through`, `About`, `Against`).

```
Title: "Exposing Services Behind CGNAT Using FRP and TCPMUX"
File:  Exposing_Services_Behind_CGNAT_Using_FRP_and_TCPMUX.md

Title: "Understanding BGE-M3 Embedding Inference and ONNX Runtime Tuning"
File:  Understanding_BGE_M3_Embedding_Inference_and_ONNX_Runtime_Tuning.md
```

## Frontmatter

Place between `---` delimiters. All fields from `src/content/config.ts`:

```yaml
---
title: "How to Do Something Cool with Technology X"
description: "A brief summary of the post, in the post's language."
createdDate: 2026-06-04
updatedDate: 2026-06-10
tags:
  - tool-name
  - Technology Concept
categories:
  - How To
  - Category Name
draft: false
---
```

| Field | Required | Type | Example | Notes |
|-------|----------|------|---------|-------|
| `title` | Yes | string | `"Exposing Services Behind CGNAT Using FRP"` | Filename derives directly from this field (spaces → underscores, APA case) |
| `description` | No | string | `"A brief 1-2 sentence summary in the post's language."` | |
| `createdDate` | Yes | date (ISO) | `2026-06-04` or `2026-06-04T01:01:01+07:00` | Can include timezone offset |
| `updatedDate` | No | date (ISO) | `2026-06-10` | Same format as `createdDate` |
| `tags` | Yes (default `[]`) | array of strings | `["uv", "Python Packaging"]` | Lowercase for tools, Title Case for concepts |
| `categories` | Yes (default `[]`) | array of strings | `["How To", "Milvus"]` | e.g. `How To`, `Milvus`, `Python` |
| `draft` | No | boolean | `false` | `true` excludes from listings |

## Writing Style

- **Tone**: Professional, technical, direct. Explain *why* behind each step.
- **Paragraphs**: Short (2-4 lines). Single-sentence paragraphs for emphasis.
- **Code blocks**: Use explicit language tags (` ```bash`, ` ```python`, ` ```toml`, ` ```text`, ` ```yaml`). Show expected output in ` ```text `.
- **Headings**: `#` title only, `##` sections, `###` subsections, `####` rarely.
- **Lists**: Heavy use of bullet lists for steps, options, and prerequisites.
- **Tables**: Use for comparisons, decision guides, summaries. Format with alignment dashes.

## Post Structure

1. **`# Title`** — matches frontmatter `title`
2. **Summary** — 2-4 bullet points: Goal, Problem, Solution, Prerequisites
3. **Background** — context, error messages, why this matters
4. **Step-by-step sections** — `## Step 1 — ...`, `## Step 2 — ...`
5. **How It Works / Architecture** — internals explanation
6. **Recommendations / Best Practices** — trade-offs, decision table
7. **Conclusion** — recap table
8. **Footnotes** — `[^key]` definitions at the very end

Use `<!--more-->` after the opening paragraph (not the frontmatter) as an excerpt separator.

## Special Elements

### Footnotes
- Reference-style only: `[^descriptive-kebab-key]`
- Key placement: immediately after term, before trailing punctuation
- Definitions at file end: `[^key]: [Display Text | Source Name](URL)`

### Callouts
```
> **Note:** Tip or additional context.
> **Warning:** Something destructive or easily missed.
> **Prerequisite:** Must be done before continuing.
```

### Images
```
![alt text](/images/blog/{year}/{month}/filename.webp "Title")
```
WebP format only. Include a title attribute.

### Mermaid
Fenced with ` ```mermaid ` and YAML frontmatter for the title:
```
```mermaid
---
title: Flow Chart Title
---
flowchart TD
    ...
```

## Workflow: Rephrasing a Draft

1. **Analyze**: Read the full draft. Identify unclear sections, run-on sentences, missing examples, weak structure.
2. **Structure**: Organize into the standard post structure (Summary → Background → Steps → How It Works → Conclusion).
3. **Rewrite**: Short paragraphs, active voice, concrete examples. Add code blocks for any commands or config. Use tables for comparisons.
4. **Verify**: Check footnotes are reference-style with descriptive keys, images use WebP, frontmatter is valid, no inline URLs for sources.
5. **File path**: Ensure the file is placed under `src/content/blog/{year}/{month}/` matching the post's `createdDate`. Create the directory if it does not exist. Remove any stray file at the root `src/content/blog/` level.
