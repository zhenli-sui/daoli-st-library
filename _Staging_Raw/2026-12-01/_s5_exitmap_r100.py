# -*- coding: utf-8 -*-
"""S5 R100 扫查项 10（出口全覆盖赋值）取证：逐件列出 VAR_OUTPUT 各量的赋值行号与 RETURN 数。"""
import re, io, os, json, glob

SCAN = [
 "DL_Process/FB_DL_FgdAbsorberLevelSeq.st",
 "DL_Process/FB_DL_CokeOvenPushSeq.st",
 "DL_Process/FB_DL_OilRefineryBatchSeq.st",
 "DL_Device/FB_DL_IceHarvestSeq.st",
 "DL_Process/FC_DL_HexaneResidualChk.st",
 "DL_Process/FC_DL_AbsorberPhTrimCalc.st",
 "DL_Process/FC_DL_CokingTimeEstimateCalc.st",
 "DL_Process/FC_DL_FgdInletSo2LoadCalc.st",
 "DL_Process/FC_DL_FgdOutletSo2LoadCalc.st",
 "DL_Device/FC_DL_IceBinFullChk.st",
 "DL_Device/FC_DL_IceStorageSocCalc.st",
 "DL_Device/FC_DL_IceWaterFilmThkCalc.st",
 "DL_Process/FC_DL_LimestoneFeedRateCalc.st",
 "DL_Process/FC_DL_MistEliminatorDpCalc.st",
 "DL_Process/FC_DL_OvenPushForceCalc.st",
 "DL_Process/FC_DL_So2RemovalEffCalc.st",
 "DL_Process/FC_DL_SulfiteOxidationRateCalc.st",
]


def analyze(path):
    src = io.open(path, encoding="utf-8", errors="replace").read()
    name = os.path.splitext(os.path.basename(path))[0]
    # 剥注释但保留行号
    body_lines = []
    inblk = False
    for ln in src.split("\n"):
        out = ""
        i = 0
        while i < len(ln):
            if inblk:
                j = ln.find("*)", i)
                if j < 0:
                    i = len(ln); continue
                inblk = False; i = j + 2; continue
            j = ln.find("(*", i)
            k = ln.find("//", i)
            if j >= 0 and (k < 0 or j < k):
                out += ln[i:j]; inblk = True; i = j + 2; continue
            if k >= 0:
                out += ln[i:k]; break
            out += ln[i:]; break
        body_lines.append(out)
    body = "\n".join(body_lines)
    lines = body.split("\n")

    outs, cur = [], None
    for ln in lines:
        u = ln.strip()
        if re.match(r"^VAR_OUTPUT\b", u, re.I): cur = outs; continue
        if re.match(r"^VAR\b", u, re.I) or re.match(r"^END_VAR\b", u, re.I): cur = None; continue
        if cur is None: continue
        m = re.match(r"^([A-Za-z_]\w*)\s*:\s*([^;]+);", u)
        if m: outs.append(m.group(1))

    assigns = {}
    for nm in outs:
        hits = []
        for i, ln in enumerate(lines, 1):
            s = ln.strip()
            if re.match(r"^%s\s*:=" % re.escape(nm), s) or re.search(r"[;]\s*%s\s*:=" % re.escape(nm), ln):
                hits.append(i)
        assigns[nm] = hits
    rets = [i for i, ln in enumerate(lines, 1) if re.match(r"^\s*RETURN\s*;", ln, re.I)]
    fcname = None
    m = re.search(r"^FUNCTION\s+(\w+)", body, re.M | re.I)
    if m: fcname = m.group(1)
    fcasg = []
    if fcname:
        for i, ln in enumerate(lines, 1):
            if re.match(r"^\s*%s\s*:=" % re.escape(fcname), ln):
                fcasg.append(i)
    case_lbl = re.findall(r"^\s*(e[A-Za-z]\w*)\s*:", body, re.M)
    return dict(file=os.path.basename(path), kind="FC" if fcname else "FB", fc=fcname,
                outs=outs, assigns=assigns, returns=rets, fc_assigns=fcasg,
                case_labels=case_lbl)


if __name__ == "__main__":
    res = []
    for p in SCAN:
        res.append(analyze(p))
    for r in res:
        print("==", r["file"], r["kind"], r["fc"] or "", "RETURN@", r["returns"])
        if r["fc"]:
            print("   FC 返回值赋值行:", r["fc_assigns"])
        for k, v in r["assigns"].items():
            print("   OUT %-16s -> %s" % (k, v))
        if r["case_labels"]:
            print("   CASE 标签:", r["case_labels"])
    json.dump(res, io.open("_Staging_Raw/2026-12-01/_s5_exitmap_r100.json", "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
