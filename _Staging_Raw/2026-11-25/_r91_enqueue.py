# -*- coding: utf-8 -*-
"""R91 入队：精选 19 条绿区候选（正文核验许可证），写 root candidate_queue.jsonl。"""
import json, hashlib, datetime, re, os, sys
sys.path.insert(0, r"C:\Library\_tools")
import oss_harvest as H

STG = r"C:\Library\_Staging_Raw\2026-11-25"
QUEUE = r"C:\Library\_Staging_Raw\candidate_queue.jsonl"
FP = r"C:\Library\_Staging_Raw\_dedup_fingerprints.json"

clean = json.load(open(os.path.join(STG, "_r91_clean.json"), encoding="utf-8"))
gaps = json.load(open(os.path.join(STG, "_r91_gaps.json"), encoding="utf-8"))
by = {(x["repo"], x["name"]): x for x in clean}

PICK = {
 "simatic-ax/LAxisCtrl": ["AxisErrorWord", "AxisStatusWord", "AxisWarningWord", "AxisControlStatus",
                          "HomingMode", "CamInStub", "GearInPosStub", "SynchronizedMotionSimulationStub",
                          "OffsetAbsoluteStub"],
 "pcdshub/lcls-twincat-general": ["ST_EcDevice", "ST_FbDiagnostics", "I_DeviceDiagnostics",
                                  "E_DeviceConnectionStatus", "E_BridgeLinkStatus", "SYSTEM_TIME_TO_RFC3339"],
 "ThorstenBrach/SRCI_CLIENT_PLC": ["ArmConfigElbow", "RobotLibraryErrorIdEnum", "AxisUnit", "ErrorReaction"],
}
CAT_OVR = {"AxisErrorWord": "DL_Motion", "AxisStatusWord": "DL_Motion", "AxisWarningWord": "DL_Motion",
           "AxisControlStatus": "DL_Motion", "HomingMode": "DL_Motion", "CamInStub": "DL_Motion",
           "GearInPosStub": "DL_Motion", "SynchronizedMotionSimulationStub": "DL_Motion",
           "OffsetAbsoluteStub": "DL_Motion", "ST_EcDevice": "DL_Device",
           "E_DeviceConnectionStatus": "DL_Device", "E_BridgeLinkStatus": "DL_Device",
           "I_DeviceDiagnostics": "DL_Device", "ST_FbDiagnostics": "DL_Device",
           "SYSTEM_TIME_TO_RFC3339": "DL_Base", "ArmConfigElbow": "DL_Motion",
           "RobotLibraryErrorIdEnum": "DL_Motion", "AxisUnit": "DL_Motion", "ErrorReaction": "DL_Motion"}

root = [json.loads(l) for l in open(QUEUE, encoding="utf-8") if l.strip()]
root_names = {r["name"].lower() for r in root}
names, norm = H.load_registry_names()
fp = H.load_fingerprints()
now = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

added, skipped = [], []
for repo, picks in PICK.items():
    for nm in picks:
        x = by.get((repo, nm))
        if not x:
            skipped.append((nm, "not-in-pool")); continue
        low = nm.lower()
        base = re.sub(r"^(fb_|fc_|i_|st_|e_|tc_|mc_|smc_|dl_)", "", low)
        if low in root_names or base.replace("_", "") in norm:
            skipped.append((nm, "name-dup")); continue
        if x["fp"] in fp:
            skipped.append((nm, "fp-dup")); continue
        g = gaps.get("%s|%s" % (repo, nm), {}).get("gaps") or x["defense_gaps"]
        g = [i for i in g if "未见明显防御缺口" not in i] or ["纯类型定义，无行为逻辑；使用方需补范围校验与默认值兜底"]
        if x["kind"] == "TYPE":
            g = g + ["类型件无运行时防护：需在消费方补越界钳位与非法位组合兜底"]
        elif nm.endswith("Stub"):
            g = g + ["仿真桩件：与真实伺服/驱动无耦合，缺周期超时与错误传播路径"]
        sig = x["signature"] or "无 VAR_INPUT（TYPE 定义）"
        e = {
            "name": nm, "suggest_category": CAT_OVR.get(nm, x["category"]), "kind": x["kind"],
            "tier": "green", "license": x["license"], "license_class": "green",
            "source_url": "https://github.com/%s/blob/%s/%s" % (repo, x["sha"], x["path"]),
            "commit": x["sha"],
            "extraction_point": "%s @ %s | kind=%s | loc=%d | 入参 %s" % (nm, x["path"], x["kind"], x["loc"], sig),
            "signature": sig, "loc": x["loc"],
            "dialect": [d for d in ("__SYSTEM", "SysFile", "TC_", "System.") if d in (x["path"] or "")],
            "defense_gaps": g[:3],
            "dedup": {"name": "pass", "fingerprint": "new", "semantic": "new"},
            "priority": 1, "fp": x["fp"], "harvested_at": now,
            "code_excerpt": None,
            "provenance": {"mode": "semantic-only", "license_verified_by": "LICENSE 正文核验",
                           "repo": repo, "round": "R91"},
        }
        e["dialect"] = e["dialect"] or []
        root.append(e); added.append(e)
        fp[x["fp"]] = nm
        root_names.add(low)

with open(QUEUE, "a", encoding="utf-8") as f:
    for e in added:
        f.write(json.dumps(e, ensure_ascii=False) + "\n")
json.dump(fp, open(FP, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
json.dump({"added": added, "skipped": skipped}, open(os.path.join(STG, "_r91_added.json"), "w",
          encoding="utf-8"), ensure_ascii=False, indent=1)
print("added", len(added), "skipped", skipped)
rows = [json.loads(l) for l in open(QUEUE, encoding="utf-8") if l.strip()]
import collections
print("queue now", len(rows), "effective", sum(1 for r in rows if r.get("status", "active") != "dropped"))
print(collections.Counter(r.get("tier") for r in rows))
print([r["name"] for r in added])
