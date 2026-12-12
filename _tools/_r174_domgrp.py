# -*- coding: utf-8 -*-
"""R174 分组域覆盖：每域给多同义词，取该域最大命中数；只打印全 0 的域。"""
import json, io

REG = r"C:\Library\INDEX_REGISTRY.json"
d = json.load(io.open(REG, encoding="utf-8"))
blob = [(c["name"] + " " + " ".join(str(t) for t in (c.get("function_tags") or []))).lower()
        for c in d["components"]]

GROUPS = {
 "合成氨/尿素": ["合成氨", "ammonia", "尿素", "urea"],
 "氯碱/烧碱": ["氯碱", "chlor-alkali", "chloralkali", "烧碱", "caustic"],
 "纯碱": ["纯碱", "soda-ash", "sodaash", "solvay"],
 "电石/PVC": ["电石", "carbide", "pvc", "氯乙烯", "vcm"],
 "甲醇/二甲醚": ["甲醇", "methanol", "二甲醚", "dme"],
 "醋酸": ["醋酸", "acetic", "醋酸乙烯"],
 "苯乙烯/聚苯乙烯": ["苯乙烯", "styrene", "聚苯乙烯"],
 "乙二醇": ["乙二醇", "glycol", "meg"],
 "双氧水": ["双氧水", "peroxide", "h2o2"],
 "硝酸": ["硝酸", "nitric"],
 "盐酸": ["盐酸", "hydrochloric"],
 "硫酸": ["硫酸", "sulfuric"],
 "多晶硅": ["多晶硅", "polysilicon", "单晶硅", "硅片", "wafer"],
 "光伏电池片": ["电池片", "cellstring", "perc", "topcon", "hjt"],
 "组串逆变": ["逆变器", "inverter", "组串", "mppt", "跟踪支架", "tracker"],
 "储能液流": ["液流", "vanadium", "全钒", "钠离子", "固态电池"],
 "锂电分容": ["分容", "grading", "化成", "formation", "叠片", "stacking"],
 "极耳焊接": ["极耳", "tabweld", "tabweld"],
 "BMS均衡": ["bms", "均衡", "balancing", "soc", "soh"],
 "电解槽": ["电解槽", "electrolyzer", "electrolysis", "电堆", "stack"],
 "双极板": ["双极板", "bipolar", "膜电极", "mea"],
 "加氢站": ["加氢站", "hydrogenstation", "储氢", "液氢", "加氢"],
 "炼油常减压": ["常减压", "cdu", "催化裂化", "fcc", "加氢裂化"],
 "油品装卸": ["装车", "装船", "loading-arm", "罐区", "tankfarm"],
 "管道输送": ["清管", "pigging", "水击", "surge", "管道", "pipeline"],
 "LNG": ["lng", "液化天然气", "汽化器", "bog"],
 "锅炉汽水": ["汽包", "drumlevel", "过热器", "superheat", "省煤器", "economizer"],
 "风烟系统": ["引风机", "送风机", "磨煤机", "mill", "空预器"],
 "给水系统": ["给水泵", "feedwater", "除氧器", "deaerator"],
 "汽轮机": ["汽轮机", "turbine", "凝汽器", "condenser", "抽汽"],
 "同步并网": ["同期", "sync", "并网", "gridtie", "一次调频"],
 "励磁": ["励磁", "excitation", "avr"],
 "电能质量": ["谐波", "harmonic", "闪变", "flicker", "电压暂降", "sag"],
 "继电保护": ["重合闸", "recloser", "距离保护", "差动", "母差", "失灵"],
 "备自投/稳控": ["备自投", "低频减载", "稳控", "黑启动"],
 "配电环网": ["环网柜", "rmu", "箱变", "台变", "分段开关"],
 "电缆局放": ["局放", "partial-discharge", "pd-", "电缆局放"],
 "采矿凿岩": ["凿岩", "drilling-jumbo", "爆破", "blast", "炸药"],
 "矿井提升": ["提升机", "hoist", "箕斗", "罐笼"],
 "磨矿分级": ["磨矿", "grinding-mill", "分级", "cyclone", "水力旋流"],
 "浮选": ["浮选", "flotation", "精矿", "concentrate"],
 "浸出萃取": ["浸出", "leach", "萃取", "solventextract", "电积", "electrowin"],
 "尾矿充填": ["尾矿", "tailing", "充填", "backfill"],
 "水泥窑": ["回转窑", "kiln", "熟料", "clinker", "预分解"],
 "生料立磨": ["立磨", "vrm", "生料", "rawmill", "粉磨"],
 "窑尾收尘": ["收尘", "bagfilter", "电除尘", "esp-"],
 "浮法玻璃": ["浮法", "float-glass", "锡槽", "tinbath", "熔窑"],
 "玻璃钢化": ["钢化", "temper", "退火", "anneal", "拉边"],
 "陶瓷辊道窑": ["辊道窑", "roller-kiln", "施釉", "glaze", "烧成"],
 "耐火浇注料": ["耐火", "refractory", "浇注料", "castable"],
 "石灰窑": ["石灰", "lime-kiln", "白灰", "消化"],
 "制浆蒸煮": ["制浆", "pulp", "蒸煮", "digest", "漂白", "bleach"],
 "打浆流送": ["打浆", "refiner", "流浆箱", "headbox", "施胶"],
 "压榨烘缸": ["压榨", "press-section", "烘缸", "dryer-cylinder", "压光", "calender"],
 "纺纱": ["纺纱", "ring-spun", "梳棉", "carding", "粗纱", "roving", "细纱"],
 "整经浆纱": ["整经", "warping", "浆纱", "sizing", "络筒", "winding-machine"],
 "织造提花": ["织造", "weaving", "提花", "jacquard", "纬密"],
 "印染印花": ["印染", "dyeing", "印花", "printing-machine", "定型", "stenter"],
 "服装裁缝": ["裁床", "cutting-table", "缝制", "sewing", "吊挂", "hanger"],
 "啤酒糖化": ["啤酒", "brewhouse", "糖化", "mash", "煮沸", "kettle"],
 "葡萄酒": ["葡萄酒", "winery", "榨汁", "must", "陈酿"],
 "乳品": ["乳品", "dairy", "均质", "homogen", "uht", "酸奶", "yogurt"],
 "饮料灌装": ["饮料", "beverage", "无菌", "aseptic", "吹瓶", "blowmold"],
 "封盖贴标": ["封盖", "capping", "贴标", "labeling", "裹包", "wrap"],
 "屠宰分割": ["屠宰", "slaughter", "分割", "deboning"],
 "冷库制冷": ["冷库", "coldstore", "速冻", "blast-freeze", "除霜", "defrost"],
 "水产养殖": ["养殖", "aquacult", "增氧", "aerator", "投饵", "feeder"],
 "温室灌溉": ["温室", "greenhouse", "滴灌", "drip", "灌溉", "irrigation"],
 "粮仓": ["粮仓", "grain-silo", "熏蒸", "fumigat", "粮温"],
 "机场行李": ["行李", "baggage", "安检", "screening", "廊桥", "登机桥"],
 "地铁信号": ["地铁", "metro", "道岔", "turnout", "闭塞", "block-signal"],
 "列车牵引": ["列车", "train", "受电弓", "pantograph", "牵引", "traction"],
 "电梯扶梯": ["电梯", "elevator", "扶梯", "escalator", "曳引", "governor-elev"],
 "供水泵站": ["供水", "watersupply", "泵站", "pumpstation", "水厂"],
 "混凝沉淀": ["混凝", "coagul", "沉淀", "sediment", "澄清", "clarif"],
 "膜法水处理": ["反渗透", "reverse-osmosis", "超滤", "ultrafilt", "纳滤", "mbr"],
 "污泥处置": ["污泥", "sludge", "脱水", "dewater", "厌氧", "anaerobic"],
 "烟气脱硫": ["脱硫", "desulf", "脱硝", "denox", "二噁英", "dioxin"],
 "碳捕集": ["碳捕集", "ccs", "碳排", "carbon-account", "碳足迹"],
 "制药压片": ["压片", "tablet-press", "包衣", "coating-pan", "冻干", "lyophil"],
 "提取层析": ["提取", "extraction", "层析", "chromatog", "结晶", "crystal"],
 "血液透析": ["透析", "dialysis", "血液", "hemodial"],
 "实验室分析": ["色谱", "chromatograph", "光谱", "spectro", "滴定", "titrat"],
 "涂装电泳": ["涂装", "paint-shop", "电泳", "ecoat", "喷漆", "spray-gun"],
 "电镀阳极氧化": ["电镀", "electroplat", "阳极氧化", "anodiz", "镀锌", "galvaniz"],
 "热处理淬火": ["淬火", "quench", "回火", "tempering", "渗碳", "carburiz"],
 "锻造": ["锻造", "forging", "模锻", "die-forg"],
 "冲压折弯": ["冲压", "stamping", "拉延", "deep-draw", "折弯", "bending"],
 "焊接": ["焊接", "welding", "弧焊", "arc-weld", "点焊", "spot-weld"],
 "无损探伤": ["探伤", "ndt", "磁粉", "magnetic-particle", "超声检测"],
 "铸造熔炼": ["铸造", "casting", "熔炼", "melting-furnace", "浇注", "pour"],
 "压铸": ["压铸", "die-cast", "diecast", "锁模"],
 "机加工": ["车削", "turning", "铣削", "milling", "钻孔", "drill"],
 "磨削": ["磨削", "grinding-wheel", "砂轮", "dressing"],
 "刀具管理": ["刀具", "tool-life", "换刀", "tool-change", "对刀"],
 "增材制造": ["3d打印", "additive-manufactur", "slm", "fdm", "铺粉"],
 "激光加工": ["激光切割", "laser-cut", "激光焊", "打标", "laser-mark"],
 "机器人关节": ["关节", "joint", "减速机", "reducer", "伺服", "servo"],
 "机器人标定": ["示教", "teach", "标定", "calibrat", "轨迹", "trajectory"],
 "AGV导航": ["agv", "amr", "导航", "navigation", "slam", "避障"],
 "立体库": ["立体库", "asrs", "堆垛机", "stacker-crane", "穿梭板", "shuttle"],
 "拣选": ["拣选", "picking", "货位", "slot", "盘点", "inventory"],
 "岸桥场桥": ["岸桥", "quay-crane", "场桥", "rtg", "集卡", "terminal-truck"],
 "船舶靠泊": ["靠泊", "berthing", "吃水", "draft", "压载", "ballast"],
 "海上平台": ["offshore", "钻井", "drilling-rig", "水下", "rov", "立管", "riser"],
 "风电叶片": ["叶片", "blade", "变桨", "pitch", "偏航", "yaw"],
 "风电传动": ["齿轮箱", "gearbox", "主轴", "main-shaft", "塔筒", "tower"],
 "水电": ["水电", "hydro", "水轮机", "turbine-hydro", "调速器", "尾水"],
 "核电": ["核电", "nuclear", "反应堆", "reactor", "稳压器", "安全壳"],
 "生物质": ["生物质", "biomass", "秸秆", "颗粒", "pellet"],
 "垃圾焚烧": ["垃圾", "waste", "焚烧", "inciner", "渗滤液", "leachate"],
}

out = []
for name, syns in GROUPS.items():
    hits = {}
    for s in syns:
        s2 = s.lower()
        n = sum(1 for b in blob if s2 in b)
        hits[s2] = n
    mx = max(hits.values())
    out.append((mx, name, hits))

out.sort(key=lambda x: x[0])
zero = [o for o in out if o[0] == 0]
low = [o for o in out if 0 < o[0] <= 2]
print("总域 %d ｜ 全零域 %d ｜ 低覆盖(1~2) %d" % (len(out), len(zero), len(low)))
print("=== 全零域（可开题） ===")
print(" / ".join(o[1] for o in zero))
print("=== 低覆盖域 ===")
for mx, name, h in low:
    tops = sorted(h.items(), key=lambda x: -x[1])[:3]
    print("  %s mx=%d  %s" % (name, mx, tops))
