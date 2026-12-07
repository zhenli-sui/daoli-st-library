# -*- coding: utf-8 -*-
import io, os
os.chdir(r"C:\Library")

p = "README.md"
s = io.open(p, encoding="utf-8").read()
s = s.replace("Total%20Components-2161%20%2F%2010%2C000", "Total%20Components-2205%20%2F%2010%2C000")
s = s.replace("SFT%20Corpus-2200%20records", "SFT%20Corpus-2244%20records")
s = s.replace("Level 2 DL--Process-610%20open", "Level 2 DL--Process-644%20open")
s = s.replace("Level 1 DL--Device-352%20open", "Level 1 DL--Device-382%20open")
s = s.replace("**Total Components: 2,161 / 10,000 (21.61%)**", "**Total Components: 2,205 / 10,000 (22.05%)**")
s = s.replace("**Version: v2.89.0**", "**Version: v2.90.0**")
s = s.replace("**SFT 语料: 2200 条**", "**SFT 语料: 2244 条**")
io.open(p, "w", encoding="utf-8").write(s)
print("README ok")

ch = io.open("CHANGELOG.md", encoding="utf-8").read()
new = """## v2.90.0 — R100 断轮抢回（2026-12-01）

### Fixed（产出流失归零）
- R99 于 11-30 23:08 启动，S3 在 23:14~23:21 把 44 件全部写盘后中断，**S4 从未执行、registry 未写** → 44 件滞留磁盘。本轮开工对账（registry 2161 / 磁盘 2205 / 差额 44 与 manifest 精确吻合）定位，全部抢回入库。
- 4 件同源命名错位：`VAR_OUTPUT` 声明 `ePhase`、函数体 86 处引用 `_ePhase`，`_ePhase` 全库无声明 → E048 + F_DECL_MISSING。S6 采用「保留出口引脚 + 补内部量 + 段尾单点映射」方案，2 行/件闭环；S4 复裁四证据链通过（全库 `VAR_OUTPUT` 中 `_` 前缀声明 0 处、库内 10 件在用同构映射）。
- `FB_DL_FgdAbsorberLevelSeq`：`fLvlFillDoneM` / `fLvlLowM` 未入非有限闸（正 Inf 会静默提前判完成）+ `eFgdLvlHold` 相无超时出口 → 均已修。
- `FC_DL_OilFfaNeutralizationCalc` 头注算例 14.18 → 141.8（与实现 141.8440 一致）。

### Changed（工具链与口径）
- **新发现工具口径陷阱**：`l2_check.py` 传不可解析路径时 RuSTy 返非零但不产 E 码 → 首错为空 → 静默计 FAIL（44 件 8 秒全灭）。这是「假 FAIL 型分母作弊」，与 11-25 的「假 PASS」互为孪生风险。修法已定：入口加 `os.path.exists` 护栏，报 rc=97 单列、不进 FAIL 分母。
- S4 本轮用 `dl_gate.py` 全量实跑 44 次（40 PASS / 4 BLOCK），与 L2 FAIL 集合完全一致，确认无口径分叉。
- `dl_gate.py --numeric` 仍不存在（argparse unrecognized），L3 自动代值为空头承诺，连续 4 轮 → 列 P0。

### Added
- 44 件入库（复杂 C4 4 / 简单 40）：脱硫 14 · 焦炉 10 · 油脂精炼 10 · 片冰机 10，全为词根饱和度 0 的真空域。
- PREFLIGHT_2026-12-01（阶段零自检落盘）。

"""
io.open("CHANGELOG.md", "w", encoding="utf-8").write(new + ch)
print("CHANGELOG ok")

add = """
## R100（2026-12-01）小结

- 入库 44 件（复杂 4 / 简单 40），总库 2,161 → **2,205**，SFT 2,200 → 2,244。三方对账归零。
- 性质为 **R99 断轮抢回**：44 件由 R99 的 S3 写盘后中断滞留，本轮 S4 → S5 → S6 → 复裁全链补齐。
- 四族真空域：FGD 脱硫 14 / 焦炉 10 / 油脂精炼 10 / 片冰机 10。

### R101 待办
1. r19_gate 加「出口映射可被早退 RETURN 跳过」机检（本轮 S4 前瞻风险，现行零覆盖）。
2. l2_check 加路径护栏（rc=97 PATH_NOT_FOUND 单列，不进 FAIL 分母）。
3. S3 模板加「声明名 vs 引用名一致性」自检（4 件同源 86 处，模板级缺陷）。
4. 4 件 FB 共 12 个故障码 CLASH 号段重排（0001_03xx 已 256/256 全满，需全局定调谁让号）。
"""
r = io.open("ROADMAP.md", encoding="utf-8").read()
io.open("ROADMAP.md", "w", encoding="utf-8").write(r + add)
print("ROADMAP ok")
