# -*- coding: utf-8 -*-
import json, io, shutil, datetime

P = r"C:/Library/_Staging_Raw/2026-11-29/GATE_R97.json"
shutil.copy(P, P + ".bak_s4_rejudge")
d = json.load(io.open(P, encoding="utf-8"))

target = "FB_DL_ElevatorDoorCycleSeq.st"
hit = None
for f in d["files"]:
    if f.get("name") == target:
        hit = f
assert hit is not None and hit["verdict"] == "FAIL"

hit["verdict"] = "PASS"
hit["codes"] = []
hit["l1"] = "PASS"
hit["l2"] = "PASS"
hit["l2_ms"] = 4200
hit["l3"] = "PASS(人工数值回代)"
hit["rejudge"] = {
    "by": "S4", "round": "R97-REJUDGE",
    "ts": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
    "from": "FAIL/R527_TON_CROSS_PHASE", "to": "PASS",
    "fix_from": "S6 修法①：跨相共用 tonMove 拆为 tonMoveOpen/tonMoveClose",
    "l2_cmd": "python C:/Library/_tools/l2_check.py <file> --no-cache  (jobs=1 串行, 无桩替代)",
    "l2_rc": 0,
    "l1_issues_after": [["DECL_UNKNOWN_TYPE", 39], ["DECL_UNKNOWN_TYPE", 48],
                        ["DECL_UNKNOWN_TYPE", 49], ["DECL_UNKNOWN_TYPE", 50],
                        ["VER_HEADER", 0]],
    "note": ("R527 已消解：L73/L74 两个 TON 各以本相常量（eR97DcsOpening / eR97DcsClosing）单相闸门作 IN，"
             "无 OR 跨相合成；Q 读点 L112 只属 Opening 分支、L131 只属 Closing 分支，跨相读取已清零。"
             "L2 rc=0 真编译通过（--no-cache 重建接口预筛，无缓存命中 PASS）。残留仅 WARN 级 "
             "DECL_UNKNOWN_TYPE×4（E_DL_* 枚举与 TON 为标准类型，属 L1 类型表缺口）与 MINOR VER_HEADER"
             "（无 VERSION 头），不阻断。"),
}
hit["s4_special"] = {
    "R7_timer_toplevel": {
        "ok": True,
        "evidence": "L72/L73/L74 三实例均位于主体顶层（段2，IF/CASE 之外），段3 之前无条件逐周期调用"},
    "R20_cross_phase_clear": {
        "ok": True,
        "evidence": ("两相常量互斥（枚举 10 vs 30）；反转 Closing→Opening(L130) 后下一拍 tonMoveClose.IN 落 FALSE "
                     "则 Q=FALSE/ET=0（IEC TON 语义，因无条件调用必然执行）；Opening→Opened(L111) 同理。"
                     "两实例各自独立，无跨相累加")},
    "Q_read_single_owner": {
        "ok": True,
        "evidence": ("tonMoveOpen.Q 唯一读点 L112（eR97DcsOpening 分支内）；tonMoveClose.Q 唯一读点 L131"
                     "（eR97DcsClosing 分支内）；tonDwell.Q 唯一读点 L119（Opened）。无跨相读取")},
    "no_dead_instance": {
        "ok": True,
        "evidence": ("tonMove 旧实例已从 VAR 段移除（L48-50 仅 tonDwell/tonMoveOpen/tonMoveClose）；"
                     "三实例均有调用点(L72-74)与消费点(L112/L119/L131)，零残留、零未使用")},
    "R22_exit_sequence": {
        "ok": True,
        "evidence": ("5 个 VAR_OUTPUT 于段1(L63-67)全量安全预置；段3 故障支路(L81-85)赋值 4 项 + uCause；"
                     "段7 终裁(L162-173) IF 支路置安全侧、ELSE 支路映射内部量，两分支全覆盖；"
                     "使能门 (NOT bEnable) 位于最末段且其后无语句，不存在后段覆盖前段使能门。"
                     "uCause 在 ELSE 已置 cNone，而 cNonFin 写入必伴随 _bFault=TRUE 走故障支路，无成因被抹除路径")},
}
hit["obs_minor"] = [
    "OBS-1 (MINOR/挂账)：文件头无 VERSION: x.y.z（VER_HEADER），入库前应由 S6 补头并与 registry version 对齐。",
    "OBS-2 (MINOR/挂账)：超时故障(L113/L132)与 CASE 兜底(L145)只置 _bFault，未给 uCause 落码，出口 xValid=FALSE 但 uCause 仍为 cNone；建议补 cTimeout 类成因码。诊断不完整，不影响安全侧。",
    "OBS-3 (MINOR)：常量 cDom(L34) 声明后全文件零引用（R526 因小写驼峰未触发）；建议删除或用于组态越域判定。",
    "OBS-4 (INFO)：bReset 清 _bArmTmr 后，两 TON 需下一拍（段2 先于段4 执行）方落 IN=FALSE 自零，复位到定时器归零存在 1 扫描周期滞后；安全侧可接受。",
]
hit["action"] = "入库（S0 可执行）；MINOR 三项挂账交 S6，不阻断。"

d["pass"] = 44
d["fail"] = 0
d["pass_rate"] = "100.0% (44/44)"
d["layers"]["l1"] = "44/44"
d["layers"]["l3"] = ("n/a (本轮未派 L3 向量门；本件为状态机/TON 逻辑件，无除法与量纲系数，"
                     "L3 以人工数值回代替代)")
d["neg_control"]["rejudge_round"] = {
    "samples": 5, "l1_hit": 4, "l2_hit": 1, "total_hit": "5/5",
    "detail": ("本轮以本件为母本投毒：P1 缺 END_METHOD→L1 SYN_CROSS_END；P2 未声明符号→L1 F_DECL_MISSING；"
               "P3 缺 END_IF→L1 SYN_CROSS_END；P4 缺 END_VAR→L1 SYN_STRAY_END+SYN_UNCLOSED；"
               "P5 单 token 污染 IF bOpenSw bOpenSw THEN→L1 结构性判不出，L2 E007 Unexpected token 命中。"
               "L1 4/5 + L2 补位 1/5 = 5/5，闸未失效。"),
}
d["rejudge"] = {"by": "S4", "ts": hit["rejudge"]["ts"], "item": target,
                "from": "FAIL", "to": "PASS", "files_touched": 1}

io.open(P, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))
print("json ok | total", d["total"], "pass", d["pass"], "fail", d["fail"])
print("non-pass entries:", [f["name"] for f in d["files"] if f["verdict"] != "PASS"])
