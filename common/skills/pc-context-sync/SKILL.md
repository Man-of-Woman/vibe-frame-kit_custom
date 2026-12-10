---
name: pc-context-sync
description: >-
  Automatically sync project context, handoff notes, .env consistency, and Git
  state when starting or finishing work across Desktop and Laptop. Use when the
  user starts a session in a synced repo or says `핸드오프` (or asks to wrap up,
  hand off, or switch PCs).
---

# PC Context Sync Skill

Use this skill to keep project environments and AI communication context consistent across PCs without per-project boilerplate scripts.

- **Explicit Handoff Command**: `핸드오프` (also triggered by "마무리해 줘", "정리하고 푸시해 줘")

## 1. Starting Work (Context Restore — Automatic)
1. Check `git status --short` and `git rev-parse --abbrev-ref HEAD`.
2. If an `origin` remote exists and the working tree is clean, offer or run `git pull --rebase` so the local workspace matches the other PC.
3. Check `.env.example` vs `.env`:
   - If `.env` is missing, tell the user to copy `.env.example` to `.env` and fill in secrets.
   - Compare key names only (never read or print secret values) and list any missing keys.
4. Read `.context/handoff.md` (or `docs/context/handoff.md` if present) and summarize:
   - Last PC used and timestamp
   - Completed items
   - Next immediate step

## 2. Finishing Work (Handoff & Safe Push — `핸드오프`)
1. Ensure `.gitignore` blocks `.env`, `.env.*` (except `!.env.example`), `*.pem`, and `*.key`.
2. Determine the handoff file path:
   - Use `docs/context/handoff.md` if `docs/context/` already exists; otherwise create/update `.context/handoff.md`.
3. Write a concise handoff note containing:
   - Machine name (`$env:COMPUTERNAME` / `hostname`) and current date/time
   - Summary of changes made in this session
   - Any newly added `.env.example` keys or dependency changes
   - Exact next step to resume on the other PC
4. Run `git status --short` to confirm no secret files are tracked or staged.
5. Stage, commit with a clear message (e.g., `chore(handoff): update context from <PC>`), and push to `origin` if configured.
