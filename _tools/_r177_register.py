# -*- coding: utf-8 -*-
"""R177 登记：40 件自研件写入 registry（全 T2；T3 运行测试未执行，不伪造）。
登记前用 unit_audit.bucket_of 复核归桶，与预期桶不符即拒登记。"""
import io, json, os, sys, datetime
from collections import Counter
sys.path.insert(0, r"C:\Library\_tools")
from unit_audit import bucket_of

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
NOW = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

# (name, cat, complexity, expect_bucket, tags)
ITEMS = [
 ("FC_DL_LimeKilnCalcinationZoneCalc", "DL_Process", "C3", "B7", ["石灰窑", "kiln", "calcination-zone", "温度分布"]),
 ("FC_DL_LimeKilnFreeLimeResidualChk", "DL_Process", "C2", "B7", ["石灰窑", "kiln", "free-cao", "滴定"]),
 ("FC_DL_CementRawMillDiffPressChk", "DL_Process", "C2", "B7", ["cement", "水泥", "raw-mill", "differential-pressure"]),
 ("FC_DL_CementKilnBaghousePulseChk", "DL_Process", "C2", "B7", ["cement", "窑", "baghouse", "脉冲清灰"]),
 ("FC_DL_FloatGlassTinBathGasRatioCalc", "DL_Process", "C3", "B7", ["glass", "玻璃", "float", "tin-bath", "保护气"]),
 ("FC_DL_GlassTemperQuenchPressChk", "DL_Process", "C2", "B7", ["glass", "玻璃", "tempering", "quench", "风压"]),
 ("FC_DL_CeramicRollerKilnZoneRampCalc", "DL_Process", "C2", "B7", ["ceramic", "陶瓷", "roller-kiln", "升温速率"]),
 ("FC_DL_TextileRovingEndBreakCalc", "DL_Process", "C1", "B7", ["纺织", "textile", "roving", "断头率"]),
 ("FC_DL_TextileWarpingBeamTensionCalc", "DL_Process", "C2", "B7", ["纺织", "textile", "warping", "片纱张力"]),
 ("FC_DL_TextileStenterOverfeedCalc", "DL_Process", "C2", "B7", ["纺织", "textile", "stenter", "超喂率"]),
 ("FC_DL_BrewMashTunStepTempCalc", "DL_Process", "C3", "B7", ["brew", "发酵", "mash-tun", "糖化", "热平衡"]),
 ("FC_DL_WineryMalolacticChk", "DL_Process", "C2", "B7", ["wine", "发酵", "malolactic", "苹乳发酵"]),
 ("FC_DL_MeatDeboningYieldCalc", "DL_Process", "C1", "B7", ["食品", "meat", "deboning", "出成率"]),
 ("FC_DL_ColdStoreDefrostCycleSched", "DL_Process", "C2", "B7", ["食品", "冷库", "coldstore", "defrost", "结霜"]),
 ("FC_DL_PharmaTabletPressForceChk", "DL_Process", "C2", "B7", ["制药", "pharma", "tablet-press", "压片力"]),
 ("FC_DL_PharmaLyophilStopperingChk", "DL_Process", "C2", "B7", ["制药", "pharma", "lyophil", "压塞"]),
 ("FC_DL_BaggageReclaimBeltLoadCalc", "DL_Process", "C1", "B7", ["物流", "airport", "baggage", "行李转盘"]),
 ("FC_DL_VanadiumFlowBatterySocEst", "DL_Process", "C4", "B7", ["储能", "battery", "vanadium-flow", "soc"]),
 ("FC_DL_CablePartialDischargeSevCalc", "DL_Process", "C3", "B7", ["配电", "cable", "partial-discharge", "局放"]),
 ("FC_DL_RecloserSequenceCoordChk", "DL_Process", "C3", "B7", ["配电", "recloser", "重合闸", "级差配合"]),
 ("FC_DL_BackupAutoTransferLogicChk", "DL_Process", "C2", "B7", ["配电", "bzt", "备自投", "闭锁"]),
 ("FC_DL_QuayCraneSpreaderSwayChk", "DL_Process", "C2", "B7", ["港口", "quay-crane", "岸桥", "sway"]),
 ("FC_DL_ARINC1553CommandFrameChk", "DL_Comm", "C3", "B4", ["arinc1553", "mil-std-1553", "command-word", "frame"]),
 ("FC_DL_FlexRayCycleFrameSlotChk", "DL_Comm", "C3", "B4", ["flexray", "static-slot", "frame", "通信周期"]),
 ("FC_DL_NMEA2000PgnFrameAssemble", "DL_Comm", "C2", "B4", ["nmea2000", "j1939", "pgn", "frame"]),
 ("FC_DL_ISOBUS11783FrameAckChk", "DL_Comm", "C2", "B4", ["isobus", "iso11783", "ack", "frame"]),
 ("FC_DL_C37118PhasorFrameScaleCalc", "DL_Comm", "C2", "B4", ["c37.118", "synchrophasor", "phasor", "frame"]),
 ("FC_DL_IEC608705101FrameAddrChk", "DL_Comm", "C2", "B4", ["iec60870-5-101", "telecontrol", "link-address", "frame"]),
 ("FC_DL_LonWorksFrameChecksumCalc", "DL_Comm", "C2", "B4", ["lonworks", "lontalk", "crc16", "checksum"]),
 ("FC_DL_WMBusFrameModeChk", "DL_Comm", "C2", "B4", ["wm-bus", "en13757", "frame", "metering"]),
 ("FC_DL_ASiSlaveFrameTimeoutChk", "DL_Comm", "C1", "B4", ["as-interface", "asi", "frame", "timeout"]),
 ("FC_DL_DiagWienerProcessRulCalc", "DL_Diag", "C4", "B5", ["diagnostics", "wiener-process", "rul", "inverse-gaussian"]),
 ("FC_DL_DiagPropCoxHazardChk", "DL_Diag", "C2", "B5", ["diagnostics", "proportional-hazard", "cox", "survival"]),
 ("FC_DL_DiagResidualGenChk", "DL_Diag", "C2", "B5", ["diagnostics", "residual", "adaptive-threshold", "ewma"]),
 ("FC_DL_DiagPcaContributionCalc", "DL_Diag", "C3", "B5", ["diagnostics", "pca", "spe", "contribution"]),
 ("FC_DL_DiagCepstrumIndexCalc", "DL_Diag", "C2", "B5", ["diagnostics", "cepstrum", "log-amplitude", "harmonic"]),
 ("FC_DL_DiagOrderTrackingAmpCalc", "DL_Diag", "C3", "B5", ["diagnostics", "order-tracking", "spectrum", "variable-speed"]),
 ("FC_DL_DiagTorsionalVibChk", "DL_Diag", "C2", "B5", ["diagnostics", "torsional-vibration", "twist-angle", "shaft"]),
 ("FC_DL_DiagBatteryResistanceChk", "DL_Diag", "C1", "B5", ["diagnostics", "battery", "internal-resistance", "degradation"]),
 ("FC_DL_MaintSafetyStockReorderCalc", "DL_Diag", "C2", "B5", ["maintenance", "safety-stock", "reorder-point", "spare-parts"]),
]

d = json.load(io.open(REG, encoding="utf-8"))
comps = d["components"]
have = {c["name"] for c in comps if isinstance(c, dict)}
added = 0
buckets = Counter()

for n, cat, cx, exp, tags in ITEMS:
    if n in have:
        print("SKIP 已存在", n)
        continue
    fp = os.path.join(LIB, cat, n + ".st")
    if not os.path.exists(fp):
        print("SKIP 缺文件", n)
        continue
    bk = bucket_of({"category": cat, "name": n, "function_tags": tags})
    if bk != exp:
        print("REJECT 归桶不符 %s exp=%s got=%s" % (n, exp, bk))
        continue
    key = n.split("_")[-1]
    lines = len(io.open(fp, encoding="utf-8", errors="ignore").read().splitlines())
    comps.append({
        "name": n, "category": cat,
        "type": "FB" if n.startswith("FB_") else "FC",
        "file_path": fp,
        "function_tags": tags,
        "complexity": cx, "lines": lines, "l2_status": "l2-pass",
        "registered_at": NOW,
        "origin": {"mode": "self-authored-cleanroom",
                   "source": "道莅自研 clean-room（零覆盖行业域 / 协议族 / 诊断算法，零代码复制）",
                   "license": "MIT", "ref_tag": "R177-MIXED"},
        "round": "R177-MIXED",
        "description": "零覆盖域自研件：%s（按公开原理与行业惯例独立实现，数值已回代）" % key,
        "_key": key.upper(), "_t": "T2",
    })
    added += 1
    buckets[bk] += 1

d["total_components"] = len(comps)
d["counts"] = dict(Counter(x["category"] for x in comps if isinstance(x, dict)))
d["last_updated"] = NOW
io.open(REG, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))
print("登记 %d 件，registry %d，桶 %s" % (added, len(comps), dict(buckets)))
