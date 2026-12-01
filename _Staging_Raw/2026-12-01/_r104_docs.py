import io, re, os

LIB = r"C:\Library"
TOT, SFT, VER = "2373", "2412", "v2.94.0"
LINES = "391,722"

# ---- README ----
p = os.path.join(LIB, "README.md")
s = io.open(p, encoding="utf-8").read()
s = s.replace("Total%20Components-2329%20%2F%2010%2C000", "Total%20Components-2373%20%2F%2010%2C000")
s = s.replace("SFT%20Corpus-2368%20records", "SFT%20Corpus-2412%20records")
s = re.sub(r"> \*\*Total Components: [\d,]+ / 10,000 \([\d.]+%\)\*\*",
           "> **Total Components: 2,373 / 10,000 (23.73%)**", s, count=1)
s = re.sub(r"\*\*Version: v2\.\d+\.\d+\*\*", "**Version: " + VER + "**", s, count=1)
s = re.sub(r"\*\*SFT 语料: [\d,]+ 条\*\*", "**SFT 语料: 2,412 条**", s, count=1)
s = re.sub(r"\*\*全库约 [\d,]+ 行（磁盘 \.st 实测口径）\*\*",
           "**全库约 " + LINES + " 行（磁盘 .st 实测口径）**", s, count=1)

banner = (
"> **R104（2026-12-01 · SH-R104 补差冲刺）**：**44 件入册（C4 8 / 简单 36）**，五族全为词根饱和度 0 真空域——"
"硫酸/硝酸生产 10 · LNG 液化与再气化 10 · 制药冻干与灭菌釜 10 · 纸浆黑液碱回收 10 · 皮革鞣制 4；"
"总库 2,329→**2,373**（23.73%），" + VER + "，SFT 2,368→**2,412**，+8,101 行，墙钟 44′。"
"**QG-2 44/44 PASS**（主控串行直调，`l2_check` 相对路径批量假 FAIL 再次复发，改自建脚本）；"
"**QG-3 回代 10 件零偏差、查重命中 0**；返修 3 件（`_fRisk` 未声明 E048 第 4 次复发 / 冻干冰层质量 10 倍低估 / 出口闸前预置），复裁 3 次全 44/44。"
"三方对账归零：registry 2,373 ≡ 磁盘 2,373，JSONL 2,412。**流失率 0**。\n"
)
idx = s.find("\n> **R97/R98")
if idx != -1:
    s = s[:idx + 1] + banner + s[idx + 1:]
else:
    s = s.replace("\n\n> **R90", "\n" + banner + "\n> **R90", 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)

# ---- CHANGELOG ----
p = os.path.join(LIB, "CHANGELOG.md")
s = io.open(p, encoding="utf-8").read()
head = """## v2.94.0 — R104 硫酸硝酸/LNG/冻干灭菌/黑液碱回收/皮革鞣制 五族（2026-12-01 · SH-R104）

- **产出 44 件**（C4 8 / 简单 36），4 整族×10 + 1 微型族×4：硫酸/硝酸接触法吸收与尾气脱硝（DL_Process）、LNG 液化与再气化冷箱/BOG/卸料（DL_Device）、制药冻干与灭菌釜升华/SIP（DL_Device）、纸浆黑液碱回收固形物/绿液苛化（DL_Algo）、皮革鞣制铬鞣植鞣配比（DL_Base）。总库 2,329 → **2,373**（23.73%），SFT 2,368 → **2,412**，+8,101 行，墙钟 44′。
- **质量**：QG-2 44/44 PASS（主控自建串行直调 `plc.exe --check`，44 件 11.4s）；QG-3 L3 回代 10 件（五族各 2）零偏差、语义查重命中 0、真缺陷 7 处/6 件；拒收 0 / 豁免 0 / 未验证 0 / 隔离 0。
- **★ 真缺陷（最高价值）**：`FC_DL_LyophilVialIceLoadCalc:98` 冰层体积乘了固形物占比却配水升华潜热 2834 kJ/kg → **冷阱负荷低估 10 倍**（1.44 vs 14.44 kW）。更关键：头注正文写「1.8 g/瓶」而头注算例②写「2000 ml→1.834 kg」= 0.18 g/瓶，**注释自身矛盾**，说明算例是从实现反抄的。修：冰层取全部装量（冻成冰的是全部装量），算例四数全部重算为 20000 ml / 18.3400 kg / 51975.5600 kJ / 14.4377 kW。
- **★ 工具链（第 2 次同型复发）**：`l2_check.py` 以相对路径批量传入时 `plc.exe` 报 `path does not exist`，**stdout 为空、无 E 码 → 静默计 FAIL**，44 件 4.7s 全灭（0.1 s/件）。R101 定的 `os.path.exists → rc=97` 护栏未真正覆盖该分支。主控改为自建脚本按 name 在 `DL_*` 下解析真实路径后 43/44 PASS（1 件真 E048），修后 44/44。**判据：单件耗时 <1s 的批先怀疑工具链。**
- **E048 家族第 4 次复发**：`FC_DL_LngStratificationIndexCalc` 用 `_fRisk` 而声明 `_bRisk`（3 处）。已下达「声明-引用一致性 grep」机检指令，从人工发现改为工具拦截。
- **`r19_gate.py` 两缺陷**：传参 >2,000 文件时 `Argument list too long`；且对部分批次只评 1 件（合计 1 件 / PASS 0）→ 静默漏检。列 R105 P0。
- 分类净增：Process 668→678 ｜ Device 392→412 ｜ Algo 262→272 ｜ Base 270→274。

"""
io.open(p, "w", encoding="utf-8", newline="").write(head + s)

# ---- ROADMAP ----
p = os.path.join(LIB, "ROADMAP.md")
s = io.open(p, encoding="utf-8").read()
head = """## R104 小结（2026-12-01 · SH-R104 补差冲刺）

- 入库 44 件（C4 8 / 简单 36），总库 2,329 → **2,373**（23.73%），SFT 2,412，+8,101 行，墙钟 44′（达标）。
- 五族：硫酸/硝酸生产 / LNG 液化与再气化 / 制药冻干与灭菌釜 / 纸浆黑液碱回收 / 皮革鞣制。
- 质量：QG-2 44/44（主控直调）、QG-3 回代 10 件零偏差、查重 0、真缺陷 7 处/6 件、返修 3 件、复裁 3 次全 44/44、流失 0。
- 硬发现：冻干冰层质量 10 倍低估且头注算例从实现反抄；`l2_check` 假 FAIL 第 2 次复发。

### R105 待办（P0，3 项）
1. **L2 正式结论一律由主控自建串行直调脚本产出**（绝对路径）；`l2_check.py` 在修好路径护栏前不作正式来源。
2. **`r19_gate.py` 修参数超长（改 `--batch-dir`）与静默只评 1 件**；同时补 R22 范式识别（数组出口 + 无 RETURN 统一裁决式）。
3. **E048「声明-引用一致性」机检**：提取全部 `_x` 标识符 ↔ VAR 段声明集，差集必须为空，WS-03 落盘前强制跑。

### R105 P1
- 5 处 MINOR 清账（死码位 4 + 死入参 1 + 注释不符 1）。
- `FC_DL_GreenLiquorCausticityCalc` CO3 当量倍数 2.0 vs TAPPI 1.0 口径复核（苛化度系统性偏高 ~10 个百分点）。
- WS-05 查重基线从 R91 快照换当前 registry 全量。

"""
io.open(p, "w", encoding="utf-8", newline="").write(head + s)

# ---- DAILY_RETRO ----
p = os.path.join(LIB, "_EXPERT_EVOLUTION", "DAILY_RETRO.md")
s = io.open(p, encoding="utf-8").read()
sec = """

## 2026-12-01 · SH-R104（当日第 5 轮 · 补差冲刺）

- 产出 44 件全入库，总库 2,373，墙钟 44′，流失 0。今日累计 212/300。
- **瓶颈量化**：① 工具链假 FAIL 消耗 6′（13.6% 墙钟），根因 `l2_check` 相对路径 + 无 E 码静默计 FAIL；② WS-03 写盘 18′（40.9%）仍是最长段；③ QG-3 回代覆盖 10/44（22.7%），漏检风险靠 S5 抽检 20 件补。
- 质量结论：44/44 双闸通过，真缺陷 3 件（10 倍口径 1 / E048 1 / 闸前预置 1），S5 报的 2 MAJOR 中 1 条经算术反证为误报（黑液温度折算符号正确：rho15 = rho + k(T-15)，k=0.45 正号即密度随温降升高）。
- 结论：48′ 硬切可达但依赖工具链稳定；工具链不修，5000 冲刺的质量数据不可信。
"""
io.open(p, "w", encoding="utf-8", newline="").write(s + sec)

print("docs updated")
