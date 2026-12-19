# 技术栈探测与预设裁剪表

在 Step 1 Explore 探测技术栈信号，并在 Step 2 Section C 组装默认的「受保护资产清单」「lockfile 监控项」「增量对齐命令」与「基线校验命令」时查阅本文件。

## 预设对照表

| 技术栈 | 探测特征文件 | 默认热缓存（Warm Cache） | 默认独立配置提醒（Copy） | 监控 lockfile 与增量对齐命令 |
| :--- | :--- | :--- | :--- | :--- |
| **Node / 前端** | `package.json` | `node_modules/`、`.tsbuildinfo`、`dist/` | — | `package-lock.json` → `npm ci`；`pnpm-lock.yaml` → `pnpm install --frozen-lockfile`；`yarn.lock` → `yarn install --frozen-lockfile` |
| **Godot** | `project.godot` | `.godot/` | —（提示排查未入库只读 `addons/` 插件是否建 `mklink /J`） | `project.godot` / 插件变更后重新导入刷新 `.godot/` |
| **Python** | `pyproject.toml` / `requirements.txt` | `.venv/`、`__pycache__/`、`.pytest_cache/` | — | `uv.lock` → `uv sync`；`requirements.txt` → `pip install -r requirements.txt` |
| **Android / Capacitor** | `android/gradlew` 或 `build.gradle*` | `android/.gradle/`、`android/app/build/`、`android/build/` | `android/local.properties`（若存在） | Gradle 依赖由槽位内各自缓存按需拉取 |
| **通用兜底（所有仓库）** | 任意仓库 | `.codegraph/`（若存在） | `.env.local` / `.env`（若存在且被忽略） | — |

## 合并与裁剪规则

- **混合栈自动叠加去重**：命中的多个技术栈全部合并，热缓存、独立配置与 lockfile 列表按路径去重，并始终叠加「通用兜底」行中实际命中的条目。
- **按实际存在裁剪**：只保留仓库内已存在或当前工具链实际产出的路径（例如未用 TypeScript 则去掉 `.tsbuildinfo`，无 `.codegraph/` 则不列入）。
- **只读共享（Junction）检查**：仅纯只读未入库目录（如 Godot 本地只读 `addons/<plugin>` 或大型只读本地资源包）列入 Junction；确认 `.gitignore` 对应规则不带尾斜杠（如 `addons/my-plugin`，非 `addons/my-plugin/`）。
- **基线校验命令推导**：优先从仓库真实配置提取（如 `package.json` 的 `scripts.build` / `scripts.test` / `scripts.validate*`、`pyproject.toml` 的 pytest 等），作为 Section C 默认推荐值交用户确认。
- **Reconcile 优先**：若目标仓库已存在 `docs/worktree-playbook.md`，以既有第 1 节用户自定义条目为基线，仅把新探测到的缺口作为可选增补项展示。
