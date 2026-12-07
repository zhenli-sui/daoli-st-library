# -*- coding: utf-8 -*-
"""R139 行业/协议密度扫描（英文族名 + 标签 + 路径三路匹配）"""
import json, re

r = json.load(open(r"C:\Library\INDEX_REGISTRY.json", encoding="utf-8"))
cs = r["components"]


def hay(c):
    return " ".join([
        str(c.get("name", "")),
        str(c.get("file_path", "")),
        " ".join(c.get("function_tags") or []),
        str(c.get("description") or ""),
    ]).lower()


GROUPS = {
    "制药/pharma": ["pharma", "制药", "tablet press", "granulat", "lyophil", "cleanroom", "gmp", "胶囊"],
    "纺织/textile": ["textile", "纺织", "loom", "spinning", "dyeing", "warp", "weft", "yarn", "染整"],
    "印刷/printing": ["printing", "印刷", "offset press", "gravure", "flexo", "ink viscosity", "套印"],
    "港口/port": ["quay", "岸桥", "spreader", "gantry", "ship unloader", "港口", "berth"],
    "矿山/mining": ["mining", "矿山", "ore", "crusher", "hoist skip", "shaft", "跑偏", "堆取料"],
    "物流/logistics": ["logistic", "物流", "sorter", "分拣", "stacker", "堆垛", "agv", "wms", "穿梭车"],
    "包装/packaging": ["packaging", "包装", "carton", "装盒", "labeling", "贴标", "shrink", "枕式"],
    "食品/food": ["food", "食品", "cip", "brew", "发酵", "灌装", "pasteur", "杀菌", "烘焙"],
    "半导体/semi": ["semiconductor", "半导体", "wafer", "litho", "etch", "cvd", "cmp", "晶圆"],
    "铸造/casting": ["casting", "铸造", "molding sand", "混砂", "熔炼", "浇注"],
    "热处理/heat": ["heat treat", "热处理", "quench", "tempering", "austenit", "carbur", "渗碳"],
    "轮胎/tire": ["tire", "tyre", "轮胎", "banbury", "calender", "vulcan", "bead", "密炼"],
    "玻璃/glass": ["glass", "玻璃", "float bath", "tempering", "annealing lehr", "熔窑"],
    "水泥/cement": ["cement", "水泥", "clinker", "bogue", "precalciner", "篦冷"],
    "造纸/paper": ["paper", "造纸", "pulp", "coater", "headbox", "压光"],
    "机床/machine": ["machine tool", "机床", "grinding", "milling", "spindle", "kienzle", "磨削"],
    "风电/wind": ["wind turbine", "风电", "pitch", "yaw", "nacelle", "偏航", "变桨"],
    "光伏/pv": ["photovolt", "光伏", "solar", "stringer", "laminat", "串焊", "层压"],
    "锂电/lithium": ["lithium", "锂电", "electrode coating", "winding tension", "formation", "化成"],
    "储能/bess": ["bess", "储能", "soc balanc", "簇管理"],
    "配电/power": ["switchgear", "配电", "breaker", "feeder", "transformer", "备自投"],
    "水处理/water": ["wastewater", "污水", "sludge", "aeration", "clarifier", "mbr", "曝气"],
    "HVAC": ["hvac", "空调", "chiller", "vav", "ahu", "enthalpy wheel"],
    "机器人/robot": ["robot", "机器人", "gripper", "end effector", "上下料"],
    "农业/agri": ["agricultur", "农业", "grain dry", "粮食", "harvest", "irrigat", "烘干"],
    "冶金/metal": ["metallurg", "冶金", "caster", "bof", "potline", "连铸", "电解铝"],
    "烟草/tobacco": ["tobacco", "烟草", "cigarette", "制丝"],
    "船舶/marine": ["marine", "船舶", "ballast", "压载", "dredger"],
    "数据中心/DC": ["data center", "数据中心", "crac", "pue", "机房"],
}

print("== 行业密度（名称+路径+标签+描述）==")
rows = []
for g, kw in GROUPS.items():
    hits = [c["name"] for c in cs if any(k in hay(c) for k in kw)]
    rows.append((len(hits), g, hits[:5]))
for n, g, ex in sorted(rows):
    print(f"{n:5d}  {g:18s} {ex}")

PROTO = {
    "IEC61850-MMS": ["61850", "mms ", "goose", "sv publisher", "ied model"],
    "DNP3": ["dnp3"],
    "OPCUA": ["opcua", "opc ua"],
    "J1939": ["j1939"],
    "BACnet": ["bacnet", "bvlc", "mstp"],
    "CANopen": ["canopen"],
    "DLT645": ["dlt645", "645", "698.45"],
    "Modbus": ["modbus"],
    "PROFINET": ["profinet", "pnio"],
    "EtherCAT": ["ethercat"],
    "CRC家族": ["crc16", "crc32", "lrc", "fletcher", "adler"],
}
print("\n== B4 协议族密度 ==")
for g, kw in PROTO.items():
    hits = [c["name"] for c in cs if any(k in hay(c) for k in kw)]
    print(f"{len(hits):5d}  {g:14s} {hits[:6]}")

print("\n== B5 结构性主题 ==")
B5 = {
    "FirstOut/首出": ["first out", "首出", "firstup"],
    "FleetCurtail/报警洪水": ["flood", "洪水", "curtail"],
    "DiagnosticTree/诊断树": ["diag tree", "diagnostic tree", "诊断树", "tree traversal"],
    "CausalMask/因果": ["causal", "因果", "root cause"],
    "HealthScore/健康度": ["health score", "健康度", "health index"],
    "MaintDue/维护到期": ["maintenance due", "维护到期", "maint interval"],
    "Chattering/抖动": ["chatter", "抖动", "debounce"],
    "PriorityArb/优先级": ["priority", "优先级", "arbitrat"],
    "AckLatch/确认锁存": ["ack latch", "confirm latch", "确认锁"],
    "RuntimeHour/运行时长": ["runtime hour", "运行时长", "operating hour", "start count"],
}
for g, kw in B5.items():
    hits = [c["name"] for c in cs if any(k in hay(c) for k in kw)]
    print(f"{len(hits):5d}  {g:18s} {hits[:6]}")
