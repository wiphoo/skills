---
name: write-blog-reference
description: Reference notes for the write-blog skill.
---
# Write Blog — Reference

Annotated examples from the wiphoo.dev blog. Use alongside `SKILL.md`.

---

## File Naming Examples

Title → Filename (direct derivation):

| Title | Filename | Notes |
|-------|----------|-------|
| `Exposing Services Behind CGNAT Using FRP and TCPMUX` | `Exposing_Services_Behind_CGNAT_Using_FRP_and_TCPMUX.md` | `Behind`‑→`Behind`, `Using`‑→`Using` (5+ letters capitalized) |
| `How to Store and Search Restaurant Data with Milvus Vector Database Part II Full-Text Search` | `How_to_Store_and_Search_Restaurant_Data_with_Milvus_Vector_Database_Part_II_Full-Text_Search.md` | `and`, `with`, `to` lowercase; `II`, `Full-Text` capitalized |
| `Resolving Boto3 Checksum Issue with S3-Compatible Services` | `Resolving_Boto3_Checksum_Issue_with_S3-Compatible_Services.md` | `with` lowercase; `S3-Compatible` preserves hyphen |
| `Easy Automate Let's Encrypt SSL with Cloudflare DNS and Certbot` | `Easy_Automate_Let's_Encrypt_SSL_with_Cloudflare_DNS_and_Certbot.md` | `Let's` preserves apostrophe |
| `Understanding BGE-M3 Embedding Inference and ONNX Runtime Tuning` | `Understanding_BGE_M3_Embedding_Inference_and_ONNX_Runtime_Tuning.md` | hyphen preserved in `BGE-M3` |

---

## Frontmatter Examples

### English Post
```yaml
---
title: "Deploying Python with uv and AWS CodeArtifact on Heroku"
description: "How to deploy a Python app that uses uv and a private AWS CodeArtifact index on Heroku, using a custom buildpack to handle authentication."
createdDate: 2026-04-01 01:01:01+07:00
tags:
  - uv
  - aws
  - codeartifact
  - heroku
  - python-packaging
categories:
  - How To
draft: false
---
```

### Thai Post
```yaml
---
title: สร้างฐานข้อมูลเวกเตอร์ (Vector Database) ด้วย Milvus สำหรับข้อมูลร้านอาหาร - บทที่ 2 Full-Text Search (Sparse Vector)
description: การใช้งาน Sparse Vector และ Full-Text Search ใน Milvus พร้อม pythainlp สำหรับค้นหาร้านอาหารด้วยข้อความภาษาไทย
createdDate: 2025-06-03 03:03:03+07:00
updatedDate: 2025-09-22 22:22:00+07:00
tags:
  - Milvus
  - Vector Database
  - Full-Text Search
  - Sparse Vector
  - Thai NLP
  - pythainlp
  - Tokenizer
categories:
  - Milvus
draft: false
---
```

> The `title` field can be in Thai while the filename is in English. `tags` use Title Case for concepts, lowercase for tools.

---

## Summary Block Pattern

From `Deploying_Python_with_uv_and_AWS_CodeArtifact_on_Heroku.md`:

```markdown
## Summary

- **Goal**: Deploy a Python app that uses `uv` and a private AWS CodeArtifact index on Heroku.
- **Problem**: Heroku's build environment has no AWS CLI and no credentials, so `uv` cannot authenticate against a private CodeArtifact index.
- **Solution**: Add a custom buildpack[...] that fetches a short-lived token during the build phase.
- **Buildpack order**: `heroku-community/awscli` → `wiphoo/heroku-buildpack-uv-codeartifact` → `heroku/python`
```

---

## Post Structure Skeleton

```markdown
# Title

## Summary

- **Goal**: ...
- **Problem**: ...
- **Solution**: ...

<!--more-->

> **Prerequisite**: ...

## Step 1 — ...

## Step 2 — ...

## How It Works

## Recommendations / Best Practices

| Scenario | Recommended approach |
|----------|----------------------|
| ... | ... |

## Conclusion

[^key]: [Display Text | Source Name](URL)
```

---

## Callout Patterns

| Pattern | Example from repo |
|---------|-------------------|
| Note (English) | `> **Note:** This post assumes pyproject.toml already has a [[tool.uv.index]] block...` |
| Warning | `> **Warning**: heroku buildpacks:clear removes all existing buildpacks. Skip it if...` |
| Tip (Thai) | `> 💡 โค้ดตัวอย่างทั้งหมดดูได้ [ที่นี่](https://go.wiphoo.dev/Crvoy0)` |
| Key insight | `> **ใจความสำคัญ**: สำหรับภาษาไทย แนะนำให้ใช้ Whitespace Tokenizer ร่วมกับ pyThaiNLP` |

---

## Footnote Format

```markdown
...using BM25 to convert text to Sparse Vector[^milvus-fulltext]...

[^milvus-fulltext]: [Full Text Search | Milvus Docs v2.6.x](https://milvus.io/docs/full-text-search.md)
[^pythainlp]: [PyThaiNLP](https://pythainlp.org/)
[^relevant-search]: _Relevant Search_ (Manning)
```

- Keys: descriptive kebab-case (`milvus-fulltext`, not `^1` or `^milvus1`)
- Placement: immediately after the term, before punctuation
- Books without URLs: italic title instead of link text
- Definitions: all together at file end, one per line

---

## Image Syntax

```markdown
![Complete Flow diagram for requesting SSL certificate](/images/blog/2025/09/create_a_ssl_certificate_from_lets_encrypt_flow.webp "Complete flow diagram for requesting SSL certificate")
```

- Images stored in `public/images/blog/{year}/{month}/` (WebP only)
- Referenced as `/images/blog/{year}/{month}/filename.webp`
- Include alt text and title attribute
- Use GIF for animated sequences: `![Sequence of Change Coins](/images/blog/2025/01/money_change_with_greedy_for_10_5_and_1_baht_coins.gif "รูปที่ 1 แสดงขั้นตอนการทอนเหรียญ")`

---

## Mermaid Diagrams

From `How_to_Solve_the_Money_Change_Problem_Using_the_Greedy_Approach.md`:

```markdown
```mermaid
---
title: Flow Chart แบบ Naive การทอนเงินด้วยเหรียญ 10 บาท, 5 บาท, และ 1 บาท
---
flowchart TD

    classDef decision fill:#FFDDC1,stroke:#FF6347,stroke-width:2px,color:#000,shape:diamond;
    classDef action fill:#D3F9D8,stroke:#4CAF50,stroke-width:2px,color:#000,shape:rect;
    classDef start_end fill:#A7C7E7,stroke:#4682B4,stroke-width:2px,color:#FFF,shape:rect;

    start[เริ่มต้น]
    terminate[จบ]

    check_remining_more_or_equal_10_baht{"เหลือจำนวนเงินที่ต้องทอนมากกว่าหรือเท่ากับ 10 บาท หรือไม่"}
    change_one_of_10_baht_coin["ทอนเงินด้วยเหรียญ 10 บาท จำนวน 1 เหรียญ"]
```
```

- Always include YAML frontmatter with `title` inside the fenced block
- Use `flowchart TD` for top-down flowcharts

---

## Decision Table

From `Deploying_Python_with_uv_and_AWS_CodeArtifact_on_Heroku.md`:

```markdown
| Scenario | Recommended approach |
|----------|----------------------|
| New Heroku app | Container stack with a `Dockerfile` |
| Existing Heroku stack app, URL must not change | This buildpack |
```

---

## Code Block Style

| Language Tag | Used For |
|-------------|----------|
| ` ```bash` | Shell commands, CLI output |
| ` ```text` | Error messages, command output samples |
| ` ```python` | Python code |
| ` ```yaml` | YAML config (Ansible, etc.) |
| ` ```toml` | TOML config (pyproject.toml, frp config) |

Show error output in ` ```text ` blocks, never hide it. Expected command output in ` ```text ` blocks too.

---

## Before/After Rephrase Example

**Before** (verbose, no structure):
```
Right now the IP v4 address is running out. Many ISPs have started using CGNAT (Carrier-Grade NAT) to conserve IPv4 addresses. However, CGNAT can make it difficult to expose services hosted on devices behind the NAT, such as home servers or IoT devices. This article will guide you through the process of exposing services behind CGNAT using FRP and TCPMUX.
```

**After** (structured, scannable):
```
ISPs use CGNAT to conserve IPv4 addresses, but it blocks inbound connections to devices behind it. This guide shows how to expose services behind CGNAT using FRP (Fast Reverse Proxy) and TCPMUX.

## Summary

- **Goal**: Expose services behind CGNAT without a public IPv4 address.
- **Solution**: FRP server on a VPS + FRP client behind CGNAT with TCPMUX multiplexing.
- **Prerequisites**: A VPS with a public IP, a device behind CGNAT.
```
