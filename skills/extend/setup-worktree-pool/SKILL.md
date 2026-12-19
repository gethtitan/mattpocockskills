---
name: setup-worktree-pool
description: "Initialize or reconcile a fixed Git worktree slot pool and write AGENTS.md/CLAUDE.md pointer plus docs/worktree-playbook.md and docs/worktree-reference.md."
disable-model-invocation: true
---

# Setup Worktree Pool

Prompt-driven initializer and idempotent reconciler for a fixed Git worktree slot pool on Windows (PowerShell 5.1 first). Explore read-only, confirm section by section, show the final write plan, pass pre-flight hard checks, then execute safely.

## Process

### Step 1: Explore (read-only)

Run read-only inspection only — make zero file or directory changes. Gather all six facts:

1. **Git repo state**: confirm valid Git repo with at least 1 commit; detect primary branch `<base>` (`git symbolic-ref --short HEAD` / `main` / `master`) and remote mode (`git remote -v` → `origin` present vs local-only).
2. **Existing worktrees**: run `git worktree list --porcelain`; record every linked worktree's path, branch (or detached), `prunable` flag, `git -C <slot> status --porcelain`, and unmerged commits (`git log <base>..<branch> --oneline`).
3. **Instruction file & existing Playbook**: check repo root for `CLAUDE.md` and `AGENTS.md` (whether `## Worktree Pool` or a legacy equivalent heading like `## 固定工作树槽位协作...` exists); check `docs/worktree-playbook.md` and `docs/worktree-reference.md` (if present, parse Playbook §1 as the **Reconcile** baseline).
4. **Candidate `<slug>` & sibling dirs**: derive ASCII lowercase `kebab-case` (`[a-z0-9-]+`) in priority order: (1) `origin` repo name → (2) ASCII repo folder name → (3) manifest name (`package.json`, `pyproject.toml`, `project.godot`, etc.) → (4) none (must ask user). Check `<parent>` (joined with PowerShell `Join-Path`) for `<slug>-slots\`, `<slug>-temp\`, `<slug>-assets\`, or legacy `*-worktrees\`.
5. **Tech stack & local assets**: read [stack-presets.md](./stack-presets.md) to match stack signals, `.gitignore` rules (flag any Junction target missing or ending with `/`), and existing ignored config files (`.env*`, `android/local.properties`).
6. **Doc language**: note if existing `AGENTS.md` / `README.md` is English-only so Section D can offer English output.

**Done when**: all 6 items are factually recorded with zero writes performed.

### Step 2: Present findings and ask (4 sections, one at a time)

Summarize findings concisely, then walk Sections A–D in order — one section, one user answer, then the next. Lead every section with the recommended default (in **Reconcile** mode, pre-fill custom values from existing `docs/worktree-playbook.md`).

- **Section A — Slug & Slot Pool**:
  - Confirm `<slug>` (strictly `[a-z0-9-]+`), slot container path (`<parent>\<slug>-slots\`), and initial slot count (new repo default: `3`, named `slot-01`..`slot-NN`).
  - Existing pool detected: default to preserving existing physical paths in Playbook; ask whether to add extra slots (new slots always use `slot-NN`).
- **Section B — Optional External Directories**:
  - Confirm whether to enable `<parent>\<slug>-temp\` and `<parent>\<slug>-assets\` (default enabled if Explore found them).
- **Section C — Protected Assets & Warm-Cache Policy**:
  - Present the merged, deduplicated table from [stack-presets.md](./stack-presets.md): protected assets (Junction / Copy / Warm Cache), monitored lockfiles, incremental align command, and baseline verify command. Ask for any untracked read-only plugins (Junction) or edits.
- **Section D — Conditional Prompts (skip entire section if zero conditions match)**:
  - **Trigger 1 (legacy fixed-branch slots, e.g. `wt/01`)**: list per-slot status; confirm detaching clean slots with zero unmerged commits (`switch --detach <base>` + `git branch -d`). Dirty slots or slots with unmerged commits are skipped and flagged.
  - **Trigger 2 (neither `CLAUDE.md` nor `AGENTS.md` exists)**: ask which single file to create; never choose for the user.
  - **Trigger 3 (existing repo docs are English-only)**: ask whether to generate Playbook/Reference in English.

**Done when**: every triggered section has an explicit user decision.

### Step 3: Final Confirm

Before any write or Git/disk command, read [playbook-template.md](./playbook-template.md) and show the user all three items for explicit approval:

1. **Pointer block diff**: exact `## Worktree Pool` block and target file (`CLAUDE.md` or `AGENTS.md`, noting if replacing a legacy equivalent heading).
2. **Docs plan**: summary (or key diff in **Reconcile** mode, preserving user customizations) for `docs/worktree-playbook.md` and `docs/worktree-reference.md`.
3. **Command plan**: exact disk/Git commands to run, plus any `.gitignore` patch suggestion if a Junction path is unignored or has a trailing `/` (never edit `.gitignore` silently).

**Done when**: the user explicitly approves the plan.

### Step 4: Pre-flight Hard Checks & Layered Execute

#### Pre-flight Hard Checks (abort immediately before any write if any check fails)

1. Valid Git repository with at least 1 commit.
2. Target `<base>` branch exists.
3. Zero `prunable` entries in `git worktree list --porcelain` (if found, block and ask the user to verify no unbacked local assets exist before manually pruning — never run `git worktree prune` silently).
4. Target slot paths are not occupied by unregistered stray files/directories (an existing container that is empty or contains only registered worktrees is reused).

#### Layered Execution

Run only approved, non-destructive setup actions:

- Create missing container and slots via `git worktree add --detach "<slot-path>" <base>`.
- Create enabled `<slug>-temp\` and `<slug>-assets\` empty root directories if missing.
- For confirmed existing read-only assets, create Junctions with `cmd /c mklink /J "<slot>\<rel>" "<src>"`; for small independent configs (`.env.local`, `android/local.properties`), copy into each slot.
- If confirmed in Section D, detach clean legacy fixed-branch slots (`git -C "<slot>" switch --detach <base>`) and remove merged legacy branches (`git branch -d <old-branch>`).
- **Single-File Policy** for root instruction file: edit `CLAUDE.md` if present, else `AGENTS.md` if present, else the single file chosen in Section D. Never create both. Replace `## Worktree Pool` (or legacy equivalent heading) in place without duplicating or altering surrounding sections. Use this exact block (substituting `<base>`):

```markdown
## Worktree Pool

- **启用条件与手册指针**：仅在需要建立 worktree 或多代理并行修改时——即运行 `/implement-spec`、派发并行写代码子代理、或用户要求隔离开发（以及处理槽位异常）——先读 [docs/worktree-playbook.md](docs/worktree-playbook.md)（异常恢复见 [docs/worktree-reference.md](docs/worktree-reference.md)）。
- **生命周期与技能覆盖**：固定槽位永久保留，归还用 `git switch --detach <base>` 替代删除；**严禁 `git worktree remove` / `prune`**。
- **未跟踪资产护栏**：保留槽位内本地插件、配置与热缓存，变更只经当前分支 commit 交付（严禁 `git clean -fdx`、`git clean -fd`、`git stash`、`git config --local`）。
```

- Write `docs/worktree-playbook.md` from [playbook-template.md](./playbook-template.md) (filling §1 with confirmed config and preserving Reconcile customizations) and `docs/worktree-reference.md` from [reference-template.md](./reference-template.md).
- Apply the `.gitignore` patch only if explicitly approved in Step 3.

#### Guardrails & Non-Destructive Stop

- Leave heavy dependency installation and build warm-up (`npm ci`, `gradle`, `uv sync`, `.venv` rebuild) to the user; output copyable commands in Step 5 instead.
- Never delete existing slots or existing `<slug>-temp\` / `<slug>-assets\` contents.
- **Non-Destructive Stop**: if any command fails mid-execution, halt immediately without calling `git worktree remove` or deleting directories, and report three sections:
  1. **Completed**: paths/files already created or updated.
  2. **Failure**: failing step and verbatim error output.
  3. **Remaining**: unexecuted items, noting that re-running `/setup-worktree-pool` after fixing the issue will reconcile idempotently.

### Step 5: Done

Summarize created/reconciled slots and written files, print any optional copyable warm-up commands (e.g. `npm ci` per slot), and note that re-running `/setup-worktree-pool` safely reconciles future changes.
