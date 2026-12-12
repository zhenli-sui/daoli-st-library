# -*- coding: utf-8 -*-
"""
道莅 ST 库 · 单元口径审计
口径来源：创始人 2026-12-03《万级库建设纲要》
  1) 计数单位 = 具有独立工程语义的代码单元（FC/FB/PROGRAM/设备模型/仿真模型）
  2) 改名、机械类型替换、无意义排列组合、空壳包装 —— 不得重复计数
  3) 数量服从质量：必须能说明来源，禁止伪造溯源/测试/编译结果

输出：
  _docs/UNIT_AUDIT.json   机器可读
  控制台 Markdown 表      供战报与看板取数
"""
import json, io, os, re, sys
from collections import Counter, defaultdict

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")

# 八主题桶（创始人纲要 第四节）
BUCKETS = [
    ("B1", "基础与实时数据结构", 1000),
    ("B2", "数学·工程计算·信号处理", 1000),
    ("B3", "控制·运动·顺序控制", 1200),
    ("B4", "通信·协议·数据格式", 1000),
    ("B5", "报警·诊断·维护", 800),
    ("B6", "通用设备与产线组件", 2000),
    ("B7", "行业应用组件", 2500),
    ("B8", "设备工艺测试仿真", 500),
]

# 跨仓库同源前缀（同一上游 POU 被不同仓库各导一遍）
REPO_PREFIX = re.compile(r"^(Osc|Axc|APLC|Fsc|Fcl|Rtn|Fct|Dcl|Tcg|Trs|Svst|Svs|Psc|Kst)", re.I)

COMM_KW = ("modbus", "crc", "frame", "串口", "can", "报文", "协议", "json", "csv",
           "byteorder", "字节序", "checksum", "校验和", "socket", "tcp", "udp",
           "register map", "寄存器映射", "heartbeat", "心跳", "reconnect", "重连",
           "j1939", "mstp", "bacnet", "apdu", "bvlc", "dnp3",
           "61850", "mms", "goose", "iec61850")
ALARM_KW = ("alarm", "报警", "诊断", "diagnos", "fault", "故障", "maintenance", "维护",
            "watchdog", "看门狗", "health", "健康", "runtime hour", "运行时长", "事件记录")
SIM_KW = ("simulat", "仿真", "virtual", "虚拟", "model", "模型", "inject", "注入")
IND_KW = ("water", "污水", "hvac", "空调", "食品", "包装", "packaging", "物流",
          "仓储", "汽车", "锂电", "光伏", "风电", "wind", "储能", "配电", "矿山",
          "mine", "港口", "port", "船舶", "marine", "机床", "纺织", "印刷", "橡塑",
          "制药", "pharma", "农业", "agri", "produce", "brew", "发酵", "锅炉",
          "boiler", "窑", "kiln", "混凝", "沉淀", "污泥", "加药", "dosing",
          "lithium", "paper", "造纸",
          "glass", "玻璃", "cement", "水泥",
          "casting", "铸造", "foundry",
          "semiconductor", "半导体", "封测", "ceramic", "陶瓷", "玻璃深加工",
          "钢铁", "冶金", "steel", "注塑", "plastic",
          # R178 扩词：基础化工 / 医疗 / 金属成形与特种加工（原词表未覆盖，行业件被误落 B6）
          "化工", "石化", "炼油", "纯碱", "氯碱", "醋酸", "苯乙烯", "双氧水",
          "盐酸", "加氢", "氢能", "透析", "医疗", "锻造", "激光", "焊接",
          "增材", "机加工", "刀具", "热处理", "电镀", "涂装",
          # R179 扩词：电力/冶金/矿山/水务/ HVAC /食品制药/物流仓储 等细分域
          "电力", "电网", "汽轮机", "汽包", "凝汽", "励磁", "母线", "差动",
          "距离保护", "低频减载", "备自投", "电缆", "变压器", "黑启动",
          "高炉", "转炉", "连铸", "轧制", "加热炉", "球磨", "浮选", "浓密",
          "尾矿", "立磨", "篦冷", "熟料", "辊道窑", "耐火", "浇注料", "钢化",
          "粮仓", "泵站", "滤池", "膜", "余氯", "混凝", "污泥", "管网",
          "冷水机组", "冷却塔", "洁净室", "换热站", "新风", "再热",
          "杀菌", "灭菌", "离心", "喷雾干燥", "压片", "冻干", "啤酒", "葡萄酒",
          "屠宰", "冷库", "冷链", "灌装", "旋盖", "贴标", "纸箱", "码垛", "缠膜",
          "立体库", "堆垛", "分拣", "岸桥", "冷藏", "agv",
          "电梯", "扶梯", "站台门", "道岔", "胀轨", "廊桥", "行李",
          "流浆箱", "定型机", "细纱", "织造", "印染",
          "温室", "滴灌", "氨制冷", "空压", "布袋", "除尘", "疏水阀",
          "汽蚀", "喘振", "喷射器", "结晶", "精馏", "塔顶", "焦化", "催化裂化",
          "硫回收", "空分", "制氢", "氯碱", "涂料")


def norm_key(x):
    """语义归一键：优先上游 POU 名，其次剥掉仓库前缀的尾部名"""
    o = x.get("origin") if isinstance(x.get("origin"), dict) else {}
    up = o.get("upstream_name")
    if up:
        return str(up).upper().replace(" ", "_")
    n = re.sub(r"^(FC|FB|ST|I|E|PRG)_DL_", "", str(x.get("name", "")))
    n = REPO_PREFIX.sub("", n)
    return n.upper()


def bucket_of(x):
    """归桶策略：分类打底，名称/标签关键词只在强特征时改写（说明文字不作证据）"""
    cat = str(x.get("category", ""))
    name = str(x.get("name", "")).lower()
    tags = " ".join(str(t) for t in (x.get("function_tags") or []) if not isinstance(t, dict)).lower()
    strong = name + " " + tags
    if any(k in strong for k in SIM_KW) or re.search(r"(^|_)sim", name):
        return "B8"
    if any(k in name for k in ("alarm", "fault", "diag", "watchdog", "health", "maint")):
        return "B5"
    if any(k in name for k in ("modbus", "crc", "frame", "can_", "json", "csv", "checksum",
                               "serial", "tcp", "udp", "byteorder", "swapbyte",
                               "mqtt", "j1939", "mstp", "bacnet", "apdu", "bvlc", "dnp3",
           "61850", "mms", "goose", "iec61850",
           "enip", "ethernet/ip", "ethernetip")):
        return "B4"
    base = {
        "DL_Base": "B1", "DL_MathData": "B2",
        "DL_Algo": "B3", "DL_Motion": "B3",
        "DL_Device": "B6", "DL_Process": "B7",
    }.get(cat, "B1")
    # Process 里若是通用工艺过程（非具体行业），归 B6
    if base == "B7" and not any(k in strong for k in IND_KW):
        return "B6"
    return base


def quality(x, text):
    """七要素覆盖（可自动判定的六项）"""
    q = {}
    q["provenance"] = bool(re.search(r"溯源.*(?:github|http|clean-room|自研|自写)", text))
    q["param_doc"] = len(re.findall(r"\(\*[^*]{4,}\*\)|//\s*\S", text)) >= 6
    q["example"] = bool(re.search(r"调用示例|示例\s*[:：]|USAGE|Example", text, re.I))
    q["test"] = bool(re.search(r"测试用例|TEST\s*CASE|断言|边界测试", text, re.I))
    q["scan"] = bool(re.search(r"扫描周期|Scan\s*Cycle|状态保持", text, re.I))
    q["env"] = bool(re.search(r"CODESYS|兼容|运行环境|平台", text))
    return q


def tier(q):
    """T3 可交付 / T2 可用 / T1 素材 / T0 待补 —— 以"能否说明来源"为底线"""
    core = q["provenance"] and q["param_doc"]
    if not core:
        return "T0"
    if q["example"] and q["test"]:
        return "T3"
    if q["example"] or q["env"]:
        return "T2"
    return "T1"


def main():
    d = json.load(io.open(REG, encoding="utf-8"))
    raw = d if isinstance(d, list) else d.get("components", [])
    items = [x for x in raw if isinstance(x, dict)]
    for x in items:
        x["_bucket"] = bucket_of(x)
        x["_key"] = norm_key(x)

    # 1) 重复组
    g = defaultdict(list)
    for x in items:
        g[x["_key"]].append(x)
    dup_groups = {k: v for k, v in g.items() if len(v) > 1}
    dup_extra = sum(len(v) for v in dup_groups.values()) - len(dup_groups)

    # 2) 文件缺失 + 质量
    dead, qual, tiers = [], Counter(), Counter()
    per_unit = {}
    for x in items:
        fp = x.get("file_path") or ""
        if not fp or not os.path.exists(fp):
            dead.append(x.get("name"))
            x["_tier"] = "X"
            tiers["X"] += 1
            continue
        try:
            text = io.open(fp, encoding="utf-8", errors="ignore").read()
        except Exception:
            text = ""
        q = quality(x, text)
        for k, v in q.items():
            qual[k] += int(v)
        t = tier(q)
        x["_tier"] = t
        tiers[t] += 1

    live = [x for x in items if x["_tier"] != "X"]

    # 3) 去重后的有效单元（每组取质量最高的一件为代表）
    rank = {"T3": 4, "T2": 3, "T1": 2, "T0": 1, "X": 0}
    distinct = {}
    for k, v in g.items():
        best = max(v, key=lambda x: rank.get(x["_tier"], 0))
        if best["_tier"] != "X":
            distinct[k] = best

    # 4) 八桶构成
    comp = Counter()
    comp_bplus = Counter()
    for x in distinct.values():
        comp[x["_bucket"]] += 1
        if rank.get(x["_tier"], 0) >= 3:
            comp_bplus[x["_bucket"]] += 1

    n_live = len(live)
    pct = lambda k: round(qual[k] / n_live * 100, 1) if n_live else 0.0

    report = {
        "generated_at": __import__("datetime").datetime.now().isoformat(timespec="seconds"),
        "registry_raw": len(items),
        "live_files": n_live,
        "dead_entries": len(dead),
        "distinct_units": len(distinct),
        "duplicate_groups": len(dup_groups),
        "inflated_entries": dup_extra,
        "tiers": dict(tiers),
        "quality_pct": {k: pct(k) for k in ("provenance", "param_doc", "example", "test", "scan", "env")},
        "buckets": [
            {"id": bid, "name": name, "target": tgt,
             "have": comp.get(bid, 0), "have_bplus": comp_bplus.get(bid, 0),
             "gap": max(0, tgt - comp.get(bid, 0))}
            for bid, name, tgt in BUCKETS
        ],
        "total_target": sum(b[2] for b in BUCKETS),
        "total_have": len(distinct),
        "total_gap": max(0, sum(b[2] for b in BUCKETS) - len(distinct)),
        "dead_sample": dead[:20],
        "dup_sample": [{"key": k, "names": [y.get("name") for y in v][:6]}
                       for k, v in sorted(dup_groups.items(), key=lambda t: -len(t[1]))[:15]],
    }

    os.makedirs(os.path.join(LIB, "_docs"), exist_ok=True)
    io.open(os.path.join(LIB, "_docs", "UNIT_AUDIT.json"), "w", encoding="utf-8").write(
        json.dumps(report, ensure_ascii=False, indent=2))

    print("## 一、口径审计")
    print(f"- registry 条目 **{len(items):,}** ｜ 可读文件 **{n_live:,}** ｜ 死链 **{len(dead)}**")
    print(f"- 去重后独立语义 **{len(distinct):,}**（重复组 {len(dup_groups)}，虚增 {dup_extra}）")
    print(f"- 质量分档 T3 可交付={tiers['T3']} ｜ T2 可用={tiers['T2']} ｜ T1 素材={tiers['T1']} ｜ T0 待补={tiers['T0']}")
    print()
    print("## 二、七要素覆盖")
    for k, v in report["quality_pct"].items():
        bar = "█" * int(v / 5) + "░" * (20 - int(v / 5))
        print(f"- {k:11s} {bar} {v:5.1f}%")
    print()
    print("## 三、八主题构成 vs 纲要")
    print("| 桶 | 主题 | 现有 | B+ | 目标 | 缺口 | 达成 |")
    print("|---|---|---:|---:|---:|---:|---:|")
    for b in report["buckets"]:
        rate = b["have"] / b["target"] * 100
        print(f"| {b['id']} | {b['name']} | {b['have']} | {b['have_bplus']} | {b['target']} | {b['gap']} | {rate:.0f}% |")
    print(f"| — | **合计** | **{report['total_have']:,}** | — | **{report['total_target']:,}** | **{report['total_gap']:,}** | "
          f"{report['total_have']/report['total_target']*100:.0f}% |")
    return report


if __name__ == "__main__":
    main()
