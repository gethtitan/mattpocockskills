# 固定工作树槽位操作手册（Worktree Pool Playbook）

## 1. 项目配置摘要

| 配置项 | 当前值 |
| :--- | :--- |
| **项目 Slug** | `<slug>` |
| **主分支 `<base>`** | `<base>` |
| **远程模式** | `<origin 远程 / 纯本地无 origin>` |
| **槽位容器与既有槽位** | `<parent>\<slug>-slots\slot-01` ~ `slot-NN`（全满时按需递增扩容 `slot-NN`，建议并发甜点 3–5 槽） |
| **外部临时区（可选）** | `<parent>\<slug>-temp\<task-slug>\`（合回 `<base>` 验收后由主代理仅删该 `<task-slug>` 子目录；未启用则写「未启用」） |
| **外部长期资产区（可选）** | `<parent>\<slug>-assets\`（永不自动清理；未启用则写「未启用」） |

### 受保护资产清单

| 分类 | 相对路径 | 来源或生成方式 | 进场必检 |
| :--- | :--- | :--- | :--- |
| **只读共享（Junction）** | `<路径或「当前无」>` | `mklink /J` 指向共享只读源（`.gitignore` 禁止带尾斜杠） | 是 / 否 |
| **槽位独立配置（Copy）** | `<路径或「当前无」>` | 从主仓库或模板独立复制到各槽位 | 是 / 否 |
| **槽位独立热缓存（Warm Cache）** | `<如 node_modules/、dist/、.codegraph/>` | 各槽位原地热保留，严禁联接、严禁 `git clean -fdx/-fd` | 否 |

### 按需依赖对齐与基线校验

- **监控的 lockfile**：`<如 package-lock.json>`
- **触发条件**：目标槽位缺失依赖目录、相对上次切换存在 lockfile 变更、或进场基线校验失败时才执行（无变更直接复用热缓存）。
- **增量对齐命令**：`<如 npm ci>`
- **基线校验命令**：`<如 npm run build>`

---

## 2. 状态模型与分支命名

- **忙闲真相源**：
  - **Idle（空闲可分配）**：`git branch --show-current` 为空（`detached HEAD`）且 `git status --porcelain` 为空；
  - **Occupied（占用中）**：`git branch --show-current` 非空；
  - **Dirty（脏槽位异常）**：`git branch --show-current` 为空但 `git status --porcelain` 非空（跳过并上报）。
- **动态任务分支命名**：
  - `.scratch` 单票：`<type>/<feature-slug>/<NN>-<short-slug>`（默认 `feat`，修 bug 用 `fix`）
  - `.scratch` 整份 Spec 集成支线：`spec/<feature-slug>`
  - 用户要求隔离开发的独立任务：`<type>/<short-desc>`

---

## 3. 主代理与独立会话操作步骤

### 3.1 同步基线并分配/认领槽位

仅在多代理并行修改、运行 `/implement-spec` 或用户要求隔离开发时启用槽位池；
槽位并行期间，主仓库作为串行集成基准固定停留于 `<base>`（`/implement-spec` 期间创建集成分支 `spec/<feature-slug>`作为基准）。

```powershell
# 1. 在主仓库对齐本地基线 <base>（纯本地仓库跳过 fetch 与 ff-only）
git fetch origin
git merge --ff-only origin/<base>   # 若本地 <base> 领先则跳过；若分叉则停止交人工

# 2. 扫描槽位池，选定一个 Idle 槽位
$slot = "<slot-path>"
git -C $slot branch --show-current  # 预期：空
git -C $slot status --porcelain     # 预期：空

# 3. 立即切出任务分支宣告占用（全满时先 git worktree add --detach 新建下一编号 slot-NN）
git -C $slot checkout -B <task-branch> <base>
```

**完成标准**：目标槽位 `branch --show-current` 精确等于 `<task-branch>`、`status --porcelain` 为空、受保护「进场必检」资产全部存在。子代理或隔离会话领槽后直接在槽位内开发提交，**默认不自行合并回主仓库**。

### 3.2 串行集成合并与归还槽位

由"merger subagent"在主仓库逐一串行合并：

```powershell
# 1. 在主仓库串行合并并验证
git switch <base>
git merge --no-ff <task-branch>
# 运行第 1 节「基线校验命令」

# 2. 确认槽位干净后切回 detached HEAD 释放分支锁
$slot = "<slot-path>"
git -C $slot status --porcelain     # 预期：空
git -C $slot switch --detach <base>

# 3. 安全删除已合并分支（探索型分支 prototype/*、research/* 跳过此步保留引用）
git branch -d <task-branch>

# 4. 若本次任务启用了外部 temp，仅删除对应任务子目录
# Remove-Item -Recurse -Force "<parent>\<slug>-temp\<task-slug>"
```

**完成标准**：基线校验通过；槽位已回到 `detached HEAD`（`branch --show-current` 为空）且 `status --porcelain` 为空；已合并任务分支已安全删除；对应 `<task-slug>` 临时子目录已清理（如有）。

---

## 4. 子代理进场与交付（4-4-4 契约）

- **主代理派发必带 4 项**：① 槽位绝对路径、② 任务分支名、③ 允许修改的模块/文件边界、④ 目标验证命令（启用 `temp` 时附 `<task-slug>` 路径）。
- **子代理进场自检 4 项（修改任何文件前必过）**：
  ```powershell
  $top = git rev-parse --show-toplevel
  $gitDir = (Resolve-Path (git rev-parse --git-dir)).Path
  $commonDir = (Resolve-Path (git rev-parse --git-common-dir)).Path
  Write-Output "TOP=$top | IS_LINKED=$($gitDir -ne $commonDir)"
  git branch --show-current
  git status --porcelain
  ```
  ① `TOP` 精确等于分配路径且 `IS_LINKED=True`；② 当前分支精确等于分配分支名；③ `status --porcelain` 为空；④ 第 1 节所有「进场必检」受保护资产存在。
- **子代理开发与完工汇报 4 项**：仅改边界内文件，变更全部通过当前分支 `git commit` 交付；完工汇报 ① 槽位名与分支名、② 最新 commit hash（确认工作区干净）、③ 已跑验证命令及结果、④ 风险/阻塞及待清理 `temp` 子目录（如有）。

---

## 5. 上游技能覆盖协议

不修改上游全局技能源码，本仓库内以下规则优先覆盖上游默认行为：

1. **`/implement-spec`**（强制启用槽位池）：
   - 严禁创建临时 worktree 或执行 Step 9 删除 worktree；所有 implementer 一律复用既有固定槽位（全满按需递增扩容），完工后以 `git switch --detach <base>` 归还；
   - 集成分支命名为 `spec/<feature-slug>`，各 ticket 在空闲槽位基于该支线切出 `feat/<feature-slug>/<NN>-<slug>`。

---

## 异常处理入口

子代理遇到脏工作区、未完成 merge/rebase/cherry-pick、`index.lock`、缺失受保护资产、分支已占用或 `prunable` 幽灵目录时，**立即停工、只报不修**；由主代理或人工按 [docs/worktree-reference.md](worktree-reference.md) 分级恢复。
