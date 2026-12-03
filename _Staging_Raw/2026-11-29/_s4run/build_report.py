# -*- coding: utf-8 -*-
import json, glob, os

W = r"C:\Library\_Staging_Raw\2026-11-29\_s4run"
base = r"C:\Library\_Staging_Raw\2026-11-29"

l1 = {}
for p in glob.glob(os.path.join(W, "l1", "*.json")):
    d = json.load(open(p, encoding="utf-8"))
    r = d["results"][0]
    hard = [i for i in r["issues"] if i["level"] in ("BLOCK", "MAJOR")]
    l1[r["file"]] = {"verdict": r["verdict"],
                     "hard": [(i["level"], i["code"], i["line"], i["detail"]) for i in hard],
                     "minor": sorted({i["code"] for i in r["issues"] if i["level"] in ("MINOR", "WARN")}),
                     "minor_lines": [(i["code"], i["line"]) for i in r["issues"] if i["level"] in ("MINOR", "WARN")]}

l2 = {}
tot_ms = 0
for line in open(os.path.join(W, "l2b.tsv"), encoding="utf-8"):
    parts = line.rstrip("\n").split("\t")
    if len(parts) < 4:
        continue
    path, rc, ms = parts[1], int(parts[2]), int(parts[3])
    msg = parts[4] if len(parts) > 4 else ""
    b = os.path.basename(path)
    l2[b] = {"rc": rc, "ms": ms, "msg": msg, "path": path}
    tot_ms += ms

NOTE = {
 "FB_DL_ElevatorDoorCycleSeq.st": "L1 MAJOR R527_TON_CROSS_PHASE @L70：tonMove 的 IN := ... AND ((_eState = eR97DcsOpening) OR (_eState = eR97DcsClosing))，两个相常量 OR 进同一 TON.IN。遇 DoorReopenLatch 反转（Closing→Opening 同周期直切）时 IN 不落 FALSE ⇒ 定时器跨相累计，卡阻超时检测被推迟，安全侧不放过。L2 真编译 rc=0（语法/语义均通过），缺陷在控制语义。",
}

files, P, F, X, U = [], 0, 0, 0, 0
for b in sorted(l2):
    a = l1.get(b, {})
    rc = l2[b]["rc"]
    codes = [h[1] for h in a.get("hard", [])]
    if rc != 0:
        v = "FAIL"
    elif a.get("verdict") in ("BLOCK", "MAJOR"):
        v = "FAIL"
    else:
        v = "PASS"
    if v == "PASS":
        P += 1
    elif v == "FAIL":
        F += 1
    note = NOTE.get(b)
    if not note:
        note = "L2 rc=0；L1 无 BLOCK/MAJOR"
        if a.get("minor"):
            note += "；仅 MINOR/WARN：" + ",".join(a["minor"])
    files.append({"name": b, "verdict": v, "codes": codes, "note": note,
                  "l1": a.get("verdict", "?"), "l2": "PASS" if rc == 0 else "FAIL",
                  "l2_ms": l2[b]["ms"], "l3": "n/a", "path": l2[b]["path"],
                  "l1_issues": a.get("minor_lines", []) + [[h[1], h[2]] for h in a.get("hard", [])]})

doc = {
 "round": "R97",
 "total": len(files), "pass": P, "fail": F, "exempt": X, "unverified": U,
 "pass_rate": "%.1f%% (%d/%d)" % (100.0 * P / max(1, P + F + X), P, P + F + X),
 "layers": {"l1": "%d/%d" % (sum(1 for f in files if f["l1"] == "PASS"), len(files)),
            "l2": "%d/%d" % (sum(1 for f in files if f["l2"] == "PASS"), len(files)),
            "l3": "n/a (本轮未派 L3 向量门)"},
 "cmd": {"l1": "python C:\\Library\\_tools\\dl_gate.py --file <each_of_44> --round R97  (逐件 44 次; 该版 CLI 无位置参数批量模式)",
         "l2": "python C:\\Library\\_tools\\l2_check.py <file> --no-cache  (严格 jobs=1, 串行 44 次, 无桩替代)"},
 "s4_extra_scan": "未声明符号加扫(S4 加扫, 非 dl_gate 原生): dl_gate 原生 F_DECL 仅硬判 _x/rtX 前缀, cNone/xFinAll 类命名默认漏判 → 用同 tokenizer 做全命名口径交叉核对, 44/44 无真实未声明符号",
 "neg_control": {"samples": 6, "l1_hit": 5, "l2_hit": 6,
                 "detail": "缺 END_FB/未声明符号/缺 END_IF/缺 END_VAR/单 token 污染/缺 END_METHOD: L1 命中 5(P5 单 token 污染漏判, 属 L1 tokenizer 非真解析器的已知边界), L2 命中 6/6"},
 "timing": {"l1_wall_s": 27, "l2_wall_s": 189, "l2_sum_ms": tot_ms},
 "files": files,
}
json.dump(doc, open(os.path.join(base, "GATE_R97.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

md = []
md.append("# GATE R97 · 编译闸门裁决（S4 编译闸门官）\n")
md.append("轮次 R97 ｜ 受检 %d 件 ｜ **PASS %d ｜ FAIL %d ｜ EXEMPT %d ｜ 未验证 %d** ｜ PASS 率 **%s**（分母 = PASS+FAIL+EXEMPT，未验证不并入）\n"
          % (len(files), P, F, X, U, doc["pass_rate"]))
md.append("## 分层结果（禁止只看总率）\n")
md.append("| 层 | 结果 | 口径 |")
md.append("|---|---|---|")
md.append("| L1 静态门 `dl_gate.py` | %s | 逐件 44 次 `--file`；43 PASS / 1 MAJOR |" % doc["layers"]["l1"])
md.append("| L2 真编译门 `l2_check.py` | %s | 严格串行 jobs=1、`--no-cache`、逐件 rc 记录；**零桩替代，44 件本体全部真编译** |" % doc["layers"]["l2"])
md.append("| L3 向量门 | n/a | 本轮未派 |\n")
md.append("## 负向对照（闸是否活着）\n")
md.append("| 投毒样本 | L1 命中 | L2 命中 | 错误码 |")
md.append("|---|---|---|---|")
md.append("| P1 缺 END_FUNCTION_BLOCK | ✅ SYN_UNCLOSED | ✅ | E007 expected KeywordEndFunctionBlock |")
md.append("| P2 未声明符号 cUndeclaredGain | ❌（F_DECL 命名口径缺口，S4 加扫命中） | ✅ | E048 Could not resolve reference |")
md.append("| P3 缺 END_IF | ✅ SYN_CROSS_END | ✅ | E006 Missing KeywordEndIf |")
md.append("| P4 缺 END_VAR | ✅ SYN_STRAY_END + SYN_UNCLOSED | ✅ | E007 expected KeywordEndVar |")
md.append("| P5 单 token 污染 `+*` | ❌（L1 为构造栈非真解析器） | ✅ | E007 expected KeywordSemicolon |")
md.append("| P6 缺 END_METHOD | ✅ SYN_CROSS_END | ✅ | E006 Missing KeywordEndMethod |")
md.append("\nL1 命中 5/6、**L2 命中 6/6** → 编译闸有效；L1 的两处漏判已在 L2 兜住。\n")
md.append("## FAIL 明细（直接派 S6，不经 S3）\n")
md.append("| # | 文件 | 行号 | 错误码 | 层 | 建议动作 |")
md.append("|---|---|---|---|---|---|")
i = 0
for f in files:
    if f["verdict"] == "FAIL":
        i += 1
        if f["codes"] == ["R527_TON_CROSS_PHASE"]:
            md.append("| %d | `%s` | L70 | R527_TON_CROSS_PHASE | L1（L2 rc=0） | 在 tonMove 前后各串一个**本相闸**：开相 TON(IN := ... AND (_eState = eR97DcsOpening))、闭相 TON(IN := ... AND (_eState = eR97DcsClosing))，各自 PT=tMove，Q 取 OR 后用于超时；若确认「累计动作看门狗」为本意，须在该行注释显式声明 `累计动作看门狗 / cumulative motion watchdog` 并说明反转不清零的后果。行为变更需作者确认，本席不改代码。 |" % (i, f["name"]))
        else:
            md.append("| %d | `%s` | - | %s | L2 | 回派编码专家按编译器报错最小修 |" % (i, f["name"], ",".join(f["codes"])))
md.append("\n## 系统性发现\n")
md.append("- **S6 自检「44/44 PASS」经独立复核成立**（未引用其结论）：L2 串行 44 次真编译 rc 全 0、零桩替代；两处模板级缺陷（34 件 FC 缺 `cNone/cNonFin/cDom` 常量、44 件缺 `xFinAll/xMidFin` 局部、7 件 FB 缺 13 个 TON/R_TRIG 实例）在本轮扫描中**未再出现**——若仍缺声明，RuSTy 必报 E048，实测 0 例。")
md.append("- **工具链缺口 1（须 S4 维护）**：`dl_gate.py` 的 F_DECL 硬判仅覆盖 `_x` / `rtX` 前缀（L290-293），`cNone/cNonFin/xFinAll` 这类项目命名默认既不 BLOCK 也不 MAJOR；`--strict-decl` 的 `local_pat` 也不含 `c`/`x` 前缀。本席已用「S4 加扫」补齐（44/44 干净），建议把该口径并入 dl_gate 正式判据并加回归样本。")
md.append("- **工具链缺口 2**：`dl_gate.py` CLI 无位置参数批量入口（仅 `--all/--changed-only/--file`），用户侧「一次传 44 路径」的调用会静默退化为全库扫描或单件。本轮改用 44 次 `--file` 规避，建议加 `--files-from`。")
md.append("- **输入卫生**：`_r97_files.txt` 为 CRLF 且末行无换行 → 首轮 `while read` 只读到 43 行且路径带 `\\r`，导致 5 类假 FAIL。本轮已 `tr -d '\\r'` 归一后重跑，**上报的 44 件结论全部来自归一后的干净路径**（首轮作废，未采信）。建议上游以 LF 落盘。")
md.append("- **0 豁免**：本批无 `PROPERTY` / `VAR_EXTERNAL` / `%I%Q%M` / `FOR..DOWNTO` 命中，符合预期。「编译器不支持」类豁免本轮无色可援引。\n")
md.append("## 逐件裁决表\n")
md.append("| # | 文件 | L1 | L2 (rc) | L3 | 综合 | 码 | 备注 |")
md.append("|---|---|---|---|---|---|---|---|")
for n, f in enumerate(files, 1):
    rc = "0" if f["l2"] == "PASS" else "≠0"
    note = "—" if f["verdict"] == "PASS" else "见 FAIL 明细"
    if f["codes"]:
        note = ("码：" + ",".join(f["codes"])) if f["verdict"] == "FAIL" else note
    md.append("| %d | `%s` | %s | %s | n/a | **%s** | %s | %s |"
              % (n, f["name"], f["l1"], rc, f["verdict"],
                 ",".join(f["codes"]) or "—", note))
md.append("\n## 判定纪律声明\n")
md.append("- 只裁决未改任何 `.st`；备份件 `.bak_r97` / `_bak_s6_r97c` 未进扫描面。")
md.append("- L2 全部 `--no-cache` 重建接口预筛（每件输出「缓存 重建」），**无缓存命中 PASS**；串行 44 次，全程未用 `--jobs>1`，故无 E004 假阳性。")
md.append("- 未验证（桩替代）= 0：本批 44 件目标均非 `I_DL_*`，`l2_check` 未触发桩替代，全部 `verified=True`。")
md.append("- 原始证据：`_s4run/l1/<件名>.json`（L1 逐件）、`_s4run/l2b.tsv`（L2 逐件 rc+耗时）、`_s4run/s4_decl_scan.py.json`（加扫）、`_s4run/poison/`（6 投毒样本）。")

open(os.path.join(base, "GATE_R97.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
print("PASS", P, "FAIL", F, "EXEMPT", X, "UNV", U, doc["pass_rate"], "l2_sum_s", tot_ms / 1000.0)
print("FAILS:", [f["name"] for f in files if f["verdict"] != "PASS"])
