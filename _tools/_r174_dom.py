# -*- coding: utf-8 -*-
"""R174 选题预检：扫 registry 的 name+function_tags，统计候选域命中数，只在 0 命中的域开题。"""
import json, io

REG = r"C:\Library\INDEX_REGISTRY.json"
d = json.load(io.open(REG, encoding="utf-8"))
blob = [(c["name"] + " " + " ".join(str(t) for t in (c.get("function_tags") or []))).lower()
        for c in d["components"]]

CANDS = """
氨合成 尿素 urea 硝铵 磷酸 磷肥 钾肥 复合肥 纯碱 烧碱 电石 黄磷 炭黑
氯乙烯 vcm 苯乙烯 styrene 聚苯乙烯 尼龙 nylon 涤纶 polyester 腈纶 氨纶 粘胶
环氧乙烷 乙二醇 丙二醇 苯酚 丙酮 二甲苯 甲苯 苯胺 丙烯腈
丙烯 propylene 丁二烯 顺丁 乙炔 合成气 syngas 煤气化 gasif 低温甲醇洗
二甲醚 dme 醋酸 acetic 醋酸乙烯 增塑剂 己内酰胺 己二酸
草酸 双氧水 peroxide 二氧化氯 次氯酸钠 亚硫酸 硝酸 nitric 盐酸
氢氟酸 氟化工 有机硅 silicone 多晶硅 polysilicon 单晶硅 硅片 wafer
电池片 cellstring 逆变器 inverter 组串 string 跟踪支架 tracker
液流电池 钠离子 固态电池 化成 formation 分容 grading 叠片 stacking
卷绕 winding 涂布 辊压 分切 slitting 极耳 tabweld 注液
电芯 cellcore 模组 module 均衡 balancing soc soh bms
电解 electrolysis 电堆 双极板 bipolar 膜电极 质子交换膜 加氢站 储氢 液氢
油 炼油 refinery 常减压 催化裂化 加氢裂化 延迟焦化 硫磺 硫回收 火炬 flare
罐区 tankfarm 装车 装船 管道 pipeline 输油 清管 pigging 水击 凝析 液化天然气 lng lpg
天然气 计量交接 热值 锅炉 boiler 汽包 过热器 再热器 省煤器 空预器
引风机 送风机 磨煤机 给水泵 除氧器 凝结水 抽汽 背压 凝汽器
汽轮机 turbine 励磁 excitation 同期 并网 调度 avc agc 一次调频
黑启动 无功 谐波 harmonic 闪变 flicker 电压暂降 sag 序分量 零序 负序
选相 重合闸 recloser 距离保护 差动 母差 失灵 备自投 低频减载 稳控
配电 feeder 环网柜 箱变 台变 分段开关 故障指示 电缆局放
采矿 mining 凿岩 爆破 blast 炸药 通风 ventilation 排水 提升机 hoist
输送带 conveyor 破碎 crusher 磨矿 grinding 浮选 flotation 浸出 leach 萃取
电积 electrowin 精矿 尾矿 tailing 充填 backfill 支护 顶板 roof
水泥 cement 熟料 clinker 回转窑 kiln 篦冷机 立磨 生料 rawmill
粉磨 均化 预分解 窑尾 收尘 bagfilter 电除尘 esp 脱硝 sncr scr
玻璃 glass 浮法 float 锡槽 退火 anneal 熔窑 拉边 切裁 钢化 temper
夹层 laminated 中空 insulating 镀膜 lowe 光伏玻璃
陶瓷 ceramic 辊道窑 喷雾干燥 施釉 glaze 烧成
耐火 refractory 砖 brick 浇注料 castable 石灰 lime 白灰 消化
造纸 paper 制浆 pulp 蒸煮 digest 漂白 bleach 打浆 refiner
流浆箱 headbox 压榨 烘缸 压光 calender 复卷 winder
施胶 填料 filler 白水
纺织 textile 纺纱 梳棉 并条 粗纱 细纱 络筒
整经 浆纱 织造 weave 提花 jacquard 印染 印花 定型
丝光 mercer 退浆 desize 碱减量 拉幅 stenter 验布
服装 garment 裁床 缝制 熨烫 吊挂
啤酒 beer 糖化 mash 煮沸 葡萄酒 wine 榨汁 陈酿 灌装 封盖 巴氏 pasteur
乳品 dairy 均质 homogen 杀菌 uht 酸奶 干酪 cheese
饮料 beverage 调配 碳酸 无菌 aseptic 吹瓶 洗瓶 贴标 label
封盖 capping 装箱 case 裹包 wrap 码垛 pallet 缠膜 stretch 喷码
屠宰 meat 分割 冷链 coldchain 速冻 冷藏 冷库 制冷 refriger
除霜 defrost
养殖 增氧 投饵 网箱 循环水 溶氧
农业 agricult 温室 greenhouse 灌溉 irrigat 滴灌 施肥 播种 收获 烘干 grain
粮仓 silo 熏蒸 虫害 仓储 warehouse 货架 rack 堆垛 穿梭车 天车
机场 行李 baggage 安检 廊桥 登机桥 助航
地铁 metro 联锁 interlock 道岔 闭塞 block atp ato
列车 制动 brake 牵引 traction 受电弓 弓网 轮轨 轨检
电梯 elevator 扶梯 escalator 曳引 traction 门机 限速 安全钳
供水 泵站 pumpstation 加药 dosing 消毒 混凝 沉淀
澄清 反渗透 超滤 纳滤 膜 bioreactor mbr 污泥 sludge
曝气 aeration 厌氧 anaerobic 沼气 biogas 除臭 中水
烟气 flue 二噁英 dioxin 重金属 汞 mercury 二氧化碳 co2
碳捕集 ccs 封存 碳排 carbon 碳足迹 碳核算
制药 pharma gmp 洁净 cleanroom 灭菌 steril 冻干 lyophil 压片 tablet
包衣 提取 extraction 层析 chromatog 疫苗 vaccine 培养 细胞 透析 dialysis 血液 医疗 medical
实验室 lab 光谱 spectro 色谱 质谱 滴定 titrat ph 电导
涂装 paint 喷漆 spray 电泳 ecoat 固化 cure 磷化 phosph
电镀 electroplating 镀锌 镀镍 镀铬 阳极氧化 anodiz 钝化 废水
热处理 heattreat 淬火 quench 回火 temper 渗碳 carburiz 感应加热 炉温
锻造 forging 模锻 冲压 stamping 拉延 折弯 bend 剪板 shear
焊接 welding 弧焊 arc 点焊 spot 激光焊 焊缝 weldseam 探伤 无损 ndt
磁粉 渗透
铸造 casting 砂型 压铸 diecast 熔炼 melt 浇注 造型 mold 落砂 抛丸
机加工 machining 车削 铣削 钻孔 drill 磨削 grind 刀具 tool
主轴 spindle 进给 feed 换刀 对刀 热变形
3d打印 additive 烧结 sls slm fdm 挤出 extrude 层高 支撑
激光 laser 切割 打标 mark 测距 雷达 lidar 视觉 vision
机器人 robot 关节 joint 谐波 harmonic 减速机 reducer 伺服 servo 编码器
示教 teach 轨迹 trajectory 插补 interpolat 正逆解 kinematics
agv amr 导航 slam 定位 localiz 地图 map 避障 激光雷达 磁条 二维码
立体库 asrs 堆垛机 穿梭板 四向 货位 slot 盘点 拣选 picking
集装箱 港口 port 岸桥 场桥 rtg 集卡 泊位 berth 堆场 yard 闸口 gate
船舶 ship 靠泊 moor 吃水 draft 稳性 stability 压载 ballast 舵 rudder
海洋 offshore 钻井 水下 rov 脐带 立管 riser 张力腿
风电 wind 叶片 blade 变桨 pitch 偏航 yaw 塔筒 tower 齿轮箱 gearbox
轴承 bearing 振动 vibra 摆度 runout 键相 轴向位移 瓦温
水电 hydro 水轮机 调速器 governor 闸门 引水 尾水 调压井 气蚀 cavit
核电 nuclear 反应堆 一回路 二回路 稳压器 安全壳 乏燃料
生物质 biomass 气化 颗粒 pellet 秸秆 垃圾 waste 焚烧 inciner
填埋 landfill 渗滤液 leachate
""".split()

seen = set()
cands = []
for c in CANDS:
    c = c.lower()
    if c and c not in seen:
        seen.add(c)
        cands.append(c)

res = []
for k in cands:
    n = sum(1 for b in blob if k in b)
    res.append((k, n))
res.sort(key=lambda x: x[1])

zero = [k for k, n in res if n == 0]
low = [(k, n) for k, n in res if 0 < n <= 2]
print("候选词 %d，0 命中 %d，1~2 命中 %d" % (len(res), len(zero), len(low)))
print("=== 0 命中 ===")
print(" ".join(zero))
print("=== 1~2 命中 ===")
print(" ".join("%s:%d" % (k, n) for k, n in low))
json.dump(dict(res), io.open(r"C:\Library\_Staging_Raw\_domcov_r174.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
