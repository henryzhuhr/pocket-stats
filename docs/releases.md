# Pocket Stats 分支与版本管理

## 分支

采用主干开发。main 保持可构建，iOS 与 Android、Store 与 Lab 共用历史。每个工作分支只处理一个主题，从最新 main 创建。合并后删除已合并的短期分支。

| 前缀 | 用途 |
| --- | --- |
| feat/、fix/ | 新能力、缺陷修复 |
| docs/、chore/ | 文档、维护与发版准备 |
| refactor/、test/、ci/ | 重构、测试、持续集成 |
| hotfix/ | 线上紧急修复，仍须经过 PR 和检查 |
| codex/ | Codex 工作分支 |

主题使用小写英文、数字和单连字符。例如 feat/battery-history、codex/release-policy。分支名不承载发布版本。无需长期 develop 或平台分支。

    git switch main
    git pull --ff-only
    git switch -c feat/battery-history

提交标题采用带 Emoji 的 Conventional Commits，例如 ✨ feat(ios): 增加电量历史。PR 默认以 main 为目标，说明兼容性、测试和回退。等待 ios、android、release-policy 通过，优先 squash 合并。禁止提交签名、设备清单及家庭令牌。

仓库管理员应在上述检查首次运行后为 main 启用 GitHub Ruleset，要求 PR 和三项检查，禁止强推与删除。单人维护时可不强制他人审批。此文件和工作流本身不会启用远程保护。

## 统一版本

遵循 [SemVer 2.0.0](https://semver.org/lang/zh-CN/)。兼容性涵盖配置文件、导出格式、OTLP 指标名称、单位、含义及支持的最低系统版本。任一平台触发的最高变更级别决定整个项目的版本。

| 变更 | 1.0.0 起 | 0.x 阶段 |
| --- | --- | --- |
| 兼容修复 | PATCH | PATCH |
| 兼容新增、弃用公告 | MINOR | MINOR |
| 删除或不兼容修改 | MAJOR | MINOR，并明确迁移步骤 |

提升高位时低位归零。公开接口稳定后再进入 1.0.0。预发布按 alpha.1、beta.1、rc.1、正式版排序。本项目仅接受这些阶段加正整数，不使用加号元数据。普通 PR 更新 CHANGELOG.md 的 Unreleased，无需每次改版本。

根目录 VERSION 记录项目版本，例如 0.2.0-rc.1。BUILD 是独立正整数，所有新版本和重新分发的构建都要递增。iOS 两个 Target 的 MARKETING_VERSION 使用数字部分 0.2.0，Android versionName 使用完整版本。CURRENT_PROJECT_VERSION 和 versionCode 共用 BUILD。提交同步后的工程文件。

## 发版

1. 从 main 创建 chore/prepare-release，编辑 VERSION 和 BUILD。首次正式发布也应递增构建号。将 Unreleased 条目移到形如 `## [0.1.0] - YYYY-MM-DD` 的实际日期标题下，保留空的 Unreleased。列出迁移步骤、限制及回退方案。
2. 依次运行以下命令。完成[两端构建](development.md)、真机验证及 [Apple](compliance/app-store.md) 和 [Google Play](compliance/google-play.md) 对应发布检查。

       python3 scripts/version.py --sync
       python3 scripts/version.py --base origin/main --ref "$(git branch --show-current)"
       python3 scripts/version.py --ref "refs/tags/v$(cat VERSION)"

3. PR 通过后合入 main。在干净且与 origin/main 一致的 main 上复核版本、变更日志、签名和产物。仅在获得发布授权后执行下列命令。

       tag="v$(cat VERSION)"
       python3 scripts/version.py --ref "refs/tags/$tag" &&
         git tag -a "$tag" -m "Pocket Stats $tag" &&
         git push origin "refs/tags/$tag"

4. 标签检查通过后再发布 GitHub Release，候选版勾选预发布。商店仅上传 Store 包。发布后不得移动标签或覆盖产物。回退时从 main 建修复分支，撤销问题改动，以新版本和更高构建号发布。
