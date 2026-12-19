# Worktree 异常处理与 Windows 安全操作参考

> 本文件仅在触发异常分支或维护 Windows 目录联接（Junction）时按需查阅。常规操作见 [docs/worktree-playbook.md](worktree-playbook.md)。

## 1. 子代理红线（遇到异常只报不修）

子代理在槽位内遇到下表任一异常时，**必须立即停止一切写入操作**，原样输出诊断命令结果上报主代理或人工：
- **严禁执行**：`git reset --hard`、`git clean -fdx`、`git clean -fd`、`git stash`、`git checkout --force`、`git worktree remove`、`git worktree prune`、`git config --local`。

## 2. 六类异常停机与分级恢复对照表

| # | 异常现象 | 诊断命令 | 主代理 / 人工分级恢复步骤 |
| :--- | :--- | :--- | :--- |
| 1 | **脏工作区**（`status --porcelain` 非空） | `git -C <slot> status -sb`、`git -C <slot> diff --stat` | 先确认未提交改动归属，由人工决定提交保留或显式丢弃，确认干净后再分配/归还 |
| 2 | **未完成 `merge`/`rebase`/`cherry-pick` 中间态** | 检查 `<git-dir>\MERGE_HEAD` / `REBASE_HEAD` / `CHERRY_PICK_HEAD` | 由人工或主代理核实上下文后执行 `--abort` 或完成冲突解决，严禁跳过直接切分支 |
| 3 | **`index.lock` 残留** | 检查 `<git-common-dir>\worktrees\<id>\index.lock` 及 `Get-Process git -ErrorAction SilentlyContinue` | 确认无活跃 Git 进程正在操作该槽位后，手动删除对应单个 `index.lock`；禁止并发盲删 |
| 4 | **缺失受保护资产**（本地插件或 `.env.local` 等） | `Test-Path "<slot>\<asset>"` | 对照 `docs/worktree-playbook.md` 第 1 节分类表补齐（只读用 `mklink /J`，可写用独立拷贝）；禁止改 `.gitignore` 绕过 |
| 5 | **分支提示 `already used by worktree`** | `git worktree list` | 定位仍占用该分支的槽位，待其正常集成并执行 `git -C <slot> switch --detach <base>` 释放分支锁后再操作 |
| 6 | **幽灵目录 / 损坏 `.git` 指针**（`worktree list` 标记 `prunable`） | `git worktree list --porcelain` | 必须先经人工确认磁盘原目录无未备份本地资产或未跟踪插件，再手动执行 `git worktree prune` 并按需重建槽位 |

## 3. Windows 目录联接（Junction）安全铁律

- **仅纯只读共享目录**允许使用 `cmd /c mklink /J "<slot>\<rel>" "<shared-readonly-src>"`；
- `.gitignore` 中对应路径**禁止带尾部斜杠**（写成 `plugins/local-plugin`，绝不写 `plugins/local-plugin/`）；
- **安全移除联接**：必须使用 `cmd /c rmdir "<slot>\<rel>"`（仅删联接指针，不删源目录）；**严禁**在 Windows PowerShell 5.1 中对 Junction 执行 `Remove-Item -Recurse`（会穿透删除源目录内容）。
