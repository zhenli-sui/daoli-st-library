# -*- coding: utf-8 -*-
"""R193 C 段：虚拟场景 14 件（origin=scenario-synth）。
域取自 _r191_probe 的 0 命中域：泵汽蚀 / 蒸汽疏水阀 / 烷基化 / 光刻 / 干法刻蚀 /
PCB 钻孔 / 液晶滴注 / 熔模型壳 / 砂型浇注 / 冷拔钢管 / 熔融纺丝 / 浆纱 / 鞋底硫化 / 压缩机喘振。
撞名闸首轮撤掉 3 题（加氢裂化氢耗 vs R191 HydrocrackerChemH2Demand / Claus 配风 vs R179
ClausAirDemandRatio / 空预器漏风 vs BoilerAirPreheaterLeakage），整题换新，未改名蒙混。
ST 体与 py 闭式同构；验收向量由 _r180_lib.emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- c01 压力钢管水锤：Joukowsky 升压与最大压力
FM.FAMS["c01"] = dict(
    ins=[('rRho', 'REAL', '水密度 kg/m3'), ('rA', 'REAL', '管道水锤波速 m/s'),
         ('rV0', 'REAL', '阀门关闭前流速 m/s'), ('rV1', 'REAL', '关闭后流速 m/s'),
         ('rPs', 'REAL', '静水压力 MPa')],
    outs=[('rDp', 'REAL', '水锤升压 MPa'), ('rPmax', 'REAL', '最大压力 MPa'),
          ('rRatio', 'REAL', '升压倍数'), ('bOk', 'BOOL', '升压是否在允许范围')],
    locs=[],
    body="""
    rDp := 0.0;                                   // 升压清零
    rPmax := 0.0;                                 // 最大压力清零
    rRatio := 0.0;                                // 升压倍数清零
    bOk := FALSE;                                 // 默认超限
    IF rRho <= 0.0 THEN                           // 密度非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rA <= 0.0 THEN                             // 波速非正
        RETURN;                                   // 无法算水锤
    END_IF;
    IF rV0 <= rV1 THEN                            // 流速未降低
        RETURN;                                   // 无升压工况
    END_IF;
    IF rPs <= 0.0 THEN                            // 静压非正
        RETURN;                                   // 参数非法
    END_IF;
    rDp := rRho * rA * (rV0 - rV1) / 1000000.0;   // Joukowsky：Pa→MPa
    rPmax := rPs + rDp;                           // 阀门处最大压力
    rRatio := rPmax / rPs;                        // 升压倍数
    IF rRatio <= 2.5 THEN                         // 压力钢管设计常用允许带
        bOk := TRUE;                              // 允许
    END_IF;
    {F} := rDp;                                   // 返回水锤升压
""",
    py="0.0 if (rRho<=0.0 or rA<=0.0 or rV0<=rV1 or rPs<=0.0) else rRho*rA*(rV0-rV1)/1000000.0",
    ret="REAL",
)

# ---- c02 架空线路弧垂：档距-应力-比载关系与对地净空
FM.FAMS["c02"] = dict(
    ins=[('rG', 'REAL', '导线比载 N/(m·mm2)'), ('rL', 'REAL', '代表档距 m'),
         ('rSigma', 'REAL', '导线水平应力 MPa'), ('rHmin', 'REAL', '挂点最小对地高度 m'),
         ('rClear', 'REAL', '规程要求最小净空 m')],
    outs=[('rSag', 'REAL', '弧垂 m'), ('rLowest', 'REAL', '最低点对地高度 m'),
          ('rTension', 'REAL', '水平张力占许用应力比'), ('bOk', 'BOOL', '净空是否满足')],
    locs=[],
    body="""
    rSag := 0.0;                                  // 弧垂清零
    rLowest := 0.0;                               // 最低点高度清零
    rTension := 0.0;                              // 张力比清零
    bOk := FALSE;                                 // 默认净空不足
    IF rG <= 0.0 THEN                             // 比载非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rL <= 0.0 THEN                             // 档距非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rSigma <= 0.0 THEN                         // 应力非正
        RETURN;                                   // 无法算弧垂
    END_IF;
    IF (rHmin <= 0.0) OR (rClear < 0.0) THEN       // 高度或净空非法
        RETURN;                                   // 参数非法
    END_IF;
    rSag := rG * rL * rL / (8.0 * rSigma);        // 抛物线近似弧垂式
    rLowest := rHmin - rSag;                      // 最低点对地高度
    rTension := rSigma / 160.0;                   // 与常用许用应力 160 MPa 之比
    IF rLowest >= rClear THEN                     // 满足规程净空
        bOk := TRUE;                              // 满足
    END_IF;
    {F} := rSag;                                  // 返回弧垂
""",
    py="0.0 if (rG<=0.0 or rL<=0.0 or rSigma<=0.0 or rHmin<=0.0 or rClear<0.0) else rG*rL*rL/(8.0*rSigma)",
    ret="REAL",
)

# ---- c03 硫酸烷基化：烷烯比与吨烷油酸耗
FM.FAMS["c03"] = dict(
    ins=[('rOlefin', 'REAL', '烯烃进料 t/h'), ('rIso', 'REAL', '异丁烷循环 t/h'),
         ('rAlkyl', 'REAL', '烷油产量 t/h'), ('rAcid', 'REAL', '新鲜酸补充 kg/h')],
    outs=[('rIsoRatio', 'REAL', '烷烯比 t/t'), ('rYield', 'REAL', '烷油收率 %'),
          ('rAcidPer', 'REAL', '吨烷油酸耗 kg/t'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rIsoRatio := 0.0;                            // 烷烯比清零
    rYield := 0.0;                               // 收率清零
    rAcidPer := 0.0;                             // 酸耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rOlefin <= 0.0 THEN                       // 烯烃量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rIso <= 0.0 THEN                          // 异丁烷量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAlkyl <= 0.0 THEN                        // 烷油量为零
        RETURN;                                  // 无法算单耗
    END_IF;
    IF rAcid < 0.0 THEN                          // 酸量为负
        RETURN;                                  // 参数非法
    END_IF;
    rIsoRatio := rIso / rOlefin;                 // 烷烯比近似按质量比
    rYield := rAlkyl / (rOlefin + rIso) * 100.0; // 烷油对总进料收率
    rAcidPer := rAcid / rAlkyl;                  // 吨烷油酸耗
    IF (rYield <= 100.0) AND (rAcidPer <= 80.0) THEN  // 物料守恒且酸耗不超限
        bOk := TRUE;                             // 有效
    END_IF;
    {F} := rAcidPer;                             // 返回吨烷油酸耗
""",
    py="0.0 if (rOlefin<=0.0 or rIso<=0.0 or rAlkyl<=0.0 or rAcid<0.0) else rAcid/rAlkyl",
    ret="REAL",
)

# ---- c04 光刻：焦深 DOF = k2·λ/NA² 与曝光时间
FM.FAMS["c04"] = dict(
    ins=[('rLambda', 'REAL', '曝光波长 nm'), ('rNA', 'REAL', '投影物镜数值孔径'),
         ('rK2', 'REAL', '焦深工艺因子'), ('rDose', 'REAL', '曝光剂量 mJ/cm2'),
         ('rI', 'REAL', '光强 mW/cm2')],
    outs=[('rRes', 'REAL', '极限分辨率 nm'), ('rDof', 'REAL', '焦深 nm'),
          ('rTime', 'REAL', '曝光时间 ms'), ('bOk', 'BOOL', '焦深是否够用')],
    locs=[],
    body="""
    rRes := 0.0;                                 // 分辨率清零
    rDof := 0.0;                                 // 焦深清零
    rTime := 0.0;                                // 曝光时间清零
    bOk := FALSE;                                // 默认焦深不足
    IF rLambda <= 0.0 THEN                       // 波长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rNA <= 0.0 THEN                           // 数值孔径非正
        RETURN;                                  // 无法算焦深
    END_IF;
    IF rK2 <= 0.0 THEN                           // 工艺因子非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rDose <= 0.0) OR (rI <= 0.0) THEN        // 剂量或光强非正
        RETURN;                                  // 无法算时间
    END_IF;
    rRes := 0.5 * rLambda / rNA;                 // Rayleigh 分辨率 k1=0.5
    rDof := rK2 * rLambda / (rNA * rNA);         // 焦深 Rayleigh 式
    rTime := rDose / rI * 1000.0;                // s → ms
    IF rDof >= 40.0 THEN                         // 193 nm 浸没式可用下限
        bOk := TRUE;                             // 焦深够用
    END_IF;
    {F} := rDof;                                 // 返回焦深
""",
    py="0.0 if (rLambda<=0.0 or rNA<=0.0 or rK2<=0.0 or rDose<=0.0 or rI<=0.0) else rK2*rLambda/(rNA*rNA)",
    ret="REAL",
)

# ---- c05 干法刻蚀：刻蚀速率与对掩膜选择比
FM.FAMS["c05"] = dict(
    ins=[('rThk0', 'REAL', '膜层初始厚度 nm'), ('rThk1', 'REAL', '膜层刻后厚度 nm'),
         ('rT', 'REAL', '刻蚀时间 s'), ('rMask0', 'REAL', '掩膜初始厚度 nm'),
         ('rMask1', 'REAL', '掩膜刻后厚度 nm')],
    outs=[('rRate', 'REAL', '膜刻蚀速率 nm/min'), ('rMaskRate', 'REAL', '掩膜刻蚀速率 nm/min'),
          ('rSel', 'REAL', '选择比'), ('rDepth', 'REAL', '刻蚀深度 nm'), ('bOk', 'BOOL', '选择比是否达标')],
    locs=[],
    body="""
    rRate := 0.0;                                // 膜速率清零
    rMaskRate := 0.0;                            // 掩膜速率清零
    rSel := 0.0;                                 // 选择比清零
    rDepth := 0.0;                               // 刻蚀深度清零
    bOk := FALSE;                                // 默认不达标
    IF rT <= 0.0 THEN                            // 时间非正
        RETURN;                                  // 无法算速率
    END_IF;
    IF (rThk0 < rThk1) OR (rThk1 < 0.0) THEN      // 厚度关系非法
        RETURN;                                  // 参数非法
    END_IF;
    IF rMask0 <= rMask1 THEN                      // 掩膜未被刻蚀
        RETURN;                                  // 选择比不可算
    END_IF;
    IF rMask1 < 0.0 THEN                          // 掩膜厚度为负
        RETURN;                                  // 参数非法
    END_IF;
    rDepth := rThk0 - rThk1;                      // 实际刻蚀深度
    rRate := rDepth / rT * 60.0;                  // nm/s → nm/min
    rMaskRate := (rMask0 - rMask1) / rT * 60.0;   // 掩膜损失速率
    rSel := rRate / rMaskRate;                    // 选择比
    IF rSel >= 5.0 THEN                           // 量产最小选择比
        bOk := TRUE;                             // 达标
    END_IF;
    {F} := rSel;                                  // 返回选择比
""",
    py="0.0 if (rT<=0.0 or rThk0<rThk1 or rThk1<0.0 or rMask0<=rMask1 or rMask1<0.0) else ((rThk0-rThk1)/rT*60.0)/((rMask0-rMask1)/rT*60.0)",
    ret="REAL",
)

# ---- c06 PCB 钻孔：叠板数受钻机叠厚与长径比双约束
FM.FAMS["c06"] = dict(
    ins=[('rThk', 'REAL', '单面板厚 mm'), ('rHole', 'REAL', '成品孔径 mm'),
         ('rMaxStack', 'REAL', '钻机最大叠厚 mm'), ('rAspectMax', 'REAL', '允许长径比上限')],
    outs=[('rAspect', 'REAL', '单板长径比'), ('rStack', 'REAL', '可叠板数'),
          ('rStackThk', 'REAL', '实际叠厚 mm'), ('bOk', 'BOOL', '是否存在可行叠板数')],
    locs=[],
    body="""
    rAspect := 0.0;                              // 长径比清零
    rStack := 0.0;                               // 叠板数清零
    rStackThk := 0.0;                            // 叠厚清零
    bOk := FALSE;                                // 默认无解
    IF rThk <= 0.0 THEN                          // 板厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHole <= 0.0 THEN                         // 孔径非正
        RETURN;                                  // 无法算长径比
    END_IF;
    IF rMaxStack <= 0.0 THEN                     // 叠厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAspectMax <= 0.0 THEN                    // 长径比上限非正
        RETURN;                                  // 参数非法
    END_IF;
    rAspect := rThk / rHole;                     // 单板长径比
    rStack := TRUNC(rMaxStack / rThk);           // 钻机叠厚允许的板数
    IF rStack * rAspect > rAspectMax THEN        // 长径比更严
        rStack := TRUNC(rAspectMax / rAspect);   // 按长径比收窄
    END_IF;
    rStackThk := rStack * rThk;                  // 实际叠厚
    IF rStackThk > 0.0 THEN                      // 至少可叠一层
        bOk := TRUE;                             // 存在可行叠板数
    END_IF;
    {F} := rStack;                               // 返回可叠板数
""",
    py="0.0 if (rThk<=0.0 or rHole<=0.0 or rMaxStack<=0.0 or rAspectMax<=0.0) else min(float(int(rMaxStack/rThk)), float(int(rAspectMax/(rThk/rHole))))",
    ret="REAL",
)

# ---- c07 液晶滴下（ODF）：单滴体积与整板液晶量
FM.FAMS["c07"] = dict(
    ins=[('rGap', 'REAL', '盒厚 um'), ('rPixW', 'REAL', '像素宽 um'),
         ('rPixH', 'REAL', '像素高 um'), ('rCount', 'REAL', '每像素滴点数'),
         ('rDensity', 'REAL', '液晶密度 g/cm3')],
    outs=[('rVol', 'REAL', '单滴体积 pL'), ('rMass', 'REAL', '整板液晶量 mg'),
          ('bOk', 'BOOL', '单滴体积是否在工艺带')],
    locs=[],
    body="""
    rVol := 0.0;                                 // 单滴体积清零
    rMass := 0.0;                                // 液晶量清零
    bOk := FALSE;                                // 默认不在带内
    IF rGap <= 0.0 THEN                          // 盒厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rPixW <= 0.0) OR (rPixH <= 0.0) THEN     // 像素尺寸非正
        RETURN;                                  // 无法算体积
    END_IF;
    IF rCount <= 0.0 THEN                        // 滴点数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDensity <= 0.0 THEN                      // 密度非正
        RETURN;                                  // 无法折质量
    END_IF;
    rVol := rGap * rPixW * rPixH / rCount / 1000.0;  // um3 ÷1000 → pL
    rMass := rGap * rPixW * rPixH * rCount * rDensity / 1000000000.0;  // 1 cm3=1E12 um3 → g，再折 mg
    IF (rVol >= 5.0) AND (rVol <= 200.0) THEN    // 滴下工艺带
        bOk := TRUE;                             // 在带内
    END_IF;
    {F} := rVol;                                 // 返回单滴体积
""",
    py="0.0 if (rGap<=0.0 or rPixW<=0.0 or rPixH<=0.0 or rCount<=0.0 or rDensity<=0.0) else rGap*rPixW*rPixH/rCount/1000.0",
    ret="REAL",
)

# ---- c08 熔模铸造：型壳厚度与所需涂层次数
FM.FAMS["c08"] = dict(
    ins=[('rLayer', 'REAL', '已完成涂层次数'), ('rPerLayer', 'REAL', '每层粘结膜厚 mm'),
         ('rStucco', 'REAL', '每层撒砂增量 mm'), ('rReqMin', 'REAL', '工艺要求最小壳厚 mm')],
    outs=[('rThk', 'REAL', '折算壳厚 mm'), ('rNeedLayer', 'REAL', '所需最少层数'),
          ('rMargin', 'REAL', '壳厚裕量 mm'), ('bOk', 'BOOL', '壳厚是否满足')],
    locs=[],
    body="""
    rThk := 0.0;                                 // 壳厚清零
    rNeedLayer := 0.0;                            // 层数清零
    rMargin := 0.0;                               // 裕量清零
    bOk := FALSE;                                 // 默认不满足
    IF rLayer <= 0.0 THEN                        // 层数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPerLayer <= 0.0 THEN                     // 单层膜厚非正
        RETURN;                                  // 无法算壳厚
    END_IF;
    IF rStucco < 0.0 THEN                        // 撒砂增量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rReqMin <= 0.0 THEN                       // 要求壳厚非正
        RETURN;                                  // 参数非法
    END_IF;
    rThk := rLayer * (rPerLayer + rStucco);      // 逐层累加壳厚
    rNeedLayer := TRUNC(rReqMin / (rPerLayer + rStucco));  // 向下取整层数
    IF rNeedLayer * (rPerLayer + rStucco) < rReqMin THEN   // 取整后不足
        rNeedLayer := rNeedLayer + 1.0;          // 补一层
    END_IF;
    rMargin := rThk - rReqMin;                   // 壳厚裕量
    IF rMargin >= 0.0 THEN                       // 壳厚够
        bOk := TRUE;                             // 满足
    END_IF;
    {F} := rThk;                                 // 返回折算壳厚
""",
    py="0.0 if (rLayer<=0.0 or rPerLayer<=0.0 or rStucco<0.0 or rReqMin<=0.0) else rLayer*(rPerLayer+rStucco)",
    ret="REAL",
)

# ---- c09 砂型铸造：经验浇注时间 t = k·√G 与所需浇注速度
FM.FAMS["c09"] = dict(
    ins=[('rWeight', 'REAL', '浇注总重 kg'), ('rCoef', 'REAL', '浇注时间系数 s/kg^0.5'),
         ('rRate', 'REAL', '实际浇注速度 kg/s'), ('rThkMin', 'REAL', '最小壁厚 mm')],
    outs=[('rTime', 'REAL', '理论浇注时间 s'), ('rRateReq', 'REAL', '所需浇注速度 kg/s'),
          ('rSpeed', 'REAL', '液面上升速度 mm/s'), ('bOk', 'BOOL', '实际速度是否够')],
    locs=[],
    body="""
    rTime := 0.0;                                // 时间清零
    rRateReq := 0.0;                             // 所需速度清零
    rSpeed := 0.0;                               // 上升速度清零
    bOk := FALSE;                                // 默认不够
    IF rWeight <= 0.0 THEN                       // 浇注重非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCoef <= 0.0 THEN                         // 系数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRate <= 0.0 THEN                         // 实际速度非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rThkMin <= 0.0 THEN                       // 壁厚非正
        RETURN;                                  // 无法算上升速度
    END_IF;
    rTime := rCoef * SQRT(rWeight);              // 经验式：随重量平方根增长
    rRateReq := rWeight / rTime;                 // 所需平均浇注速度
    rSpeed := rThkMin / rTime;                   // 铸件液面上升速度
    IF rRate >= rRateReq THEN                    // 实际速度覆盖需求
        bOk := TRUE;                             // 够用
    END_IF;
    {F} := rTime;                                // 返回理论浇注时间
""",
    py="0.0 if (rWeight<=0.0 or rCoef<=0.0 or rRate<=0.0 or rThkMin<=0.0) else rCoef*math.sqrt(rWeight)",
    ret="REAL",
)

# ---- c10 冷拔钢管：减面率与拔制力（含模角摩擦项）
FM.FAMS["c10"] = dict(
    ins=[('rD0', 'REAL', '坯管外径 mm'), ('rS0', 'REAL', '坯管壁厚 mm'),
         ('rD1', 'REAL', '成品外径 mm'), ('rS1', 'REAL', '成品壁厚 mm'),
         ('rSigma', 'REAL', '材料抗拉强度 MPa'), ('rMu', 'REAL', '摩擦系数'),
         ('rAlpha', 'REAL', '拔模半角 度')],
    outs=[('rA0', 'REAL', '坯管断面积 mm2'), ('rA1', 'REAL', '成品断面积 mm2'),
          ('rRed', 'REAL', '减面率 %'), ('rForce', 'REAL', '拔制力 kN'), ('bOk', 'BOOL', '减面率是否可拔')],
    locs=[],
    body="""
    rA0 := 0.0;                                  // 坯管面积清零
    rA1 := 0.0;                                  // 成品面积清零
    rRed := 0.0;                                 // 减面率清零
    rForce := 0.0;                               // 拔制力清零
    bOk := FALSE;                                // 默认不可拔
    IF (rD0 <= 0.0) OR (rS0 <= 0.0) THEN         // 坯管尺寸非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rD1 <= 0.0) OR (rS1 <= 0.0) THEN         // 成品尺寸非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSigma <= 0.0 THEN                        // 强度非正
        RETURN;                                  // 无法算力
    END_IF;
    IF (rAlpha <= 0.0) OR (rAlpha >= 45.0) THEN  // 模角越界
        RETURN;                                  // 参数非法
    END_IF;
    rA0 := 3.14159265 * (rD0 - rS0) * rS0;       // 环断面积
    rA1 := 3.14159265 * (rD1 - rS1) * rS1;       // 环断面积
    IF rA1 >= rA0 THEN                           // 面积未减小
        RETURN;                                  // 非拔制工况
    END_IF;
    rRed := (rA0 - rA1) / rA0 * 100.0;           // 减面率
    rForce := rA1 * rSigma * LN(rA0 / rA1)       // 变形功项
            * (1.0 + rMu / TAN(rAlpha * 0.0174532925)) / 1000.0;  // 摩擦项，N→kN
    IF rRed <= 35.0 THEN                         // 单道次允许减面率
        bOk := TRUE;                             // 可拔
    END_IF;
    {F} := rForce;                               // 返回拔制力
""",
    py="0.0 if (rD0<=0.0 or rS0<=0.0 or rD1<=0.0 or rS1<=0.0 or rSigma<=0.0 or rAlpha<=0.0 or rAlpha>=45.0) else math.pi*(rD1-rS1)*rS1*rSigma*math.log((math.pi*(rD0-rS0)*rS0)/(math.pi*(rD1-rS1)*rS1))*(1.0+rMu/math.tan(rAlpha*0.0174532925))/1000.0",
    ret="REAL",
)

# ---- c11 熔融纺丝：卷绕拉伸比与纤度比一致性
FM.FAMS["c11"] = dict(
    ins=[('rV1', 'REAL', '卷绕速度 m/min'), ('rV0', 'REAL', '纺丝吐出速度 m/min'),
         ('rDen0', 'REAL', '初生丝纤度 dtex'), ('rDen1', 'REAL', '成品纤度 dtex')],
    outs=[('rDraw', 'REAL', '机械拉伸比'), ('rDenRatio', 'REAL', '纤度比'),
          ('rDev', 'REAL', '一致性偏差 %'), ('rOut', 'REAL', '单位时间产量指数'), ('bOk', 'BOOL', '是否一致')],
    locs=[],
    body="""
    rDraw := 0.0;                                // 拉伸比清零
    rDenRatio := 0.0;                            // 纤度比清零
    rDev := 0.0;                                 // 偏差清零
    rOut := 0.0;                                 // 产量指数清零
    bOk := FALSE;                                // 默认不一致
    IF (rV1 <= 0.0) OR (rV0 <= 0.0) THEN         // 速度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rDen0 <= 0.0) OR (rDen1 <= 0.0) THEN     // 纤度非正
        RETURN;                                  // 参数非法
    END_IF;
    rDraw := rV1 / rV0;                          // 机械拉伸比
    rDenRatio := rDen0 / rDen1;                  // 质量守恒下的纤度比
    rDev := ABS(rDraw - rDenRatio) / rDenRatio * 100.0;  // 两者互校
    rOut := rV1 * rDen1 / 10000.0;               // 单位时间产量指数
    IF rDev <= 5.0 THEN                          // 允许 5 % 取样与计量误差
        bOk := TRUE;                             // 一致
    END_IF;
    {F} := rDraw;                                // 返回机械拉伸比
""",
    py="0.0 if (rV1<=0.0 or rV0<=0.0 or rDen0<=0.0 or rDen1<=0.0) else rV1/rV0",
    ret="REAL",
)

# ---- c12 浆纱：上浆率与浆料利用率
FM.FAMS["c12"] = dict(
    ins=[('rGreige', 'REAL', '原纱干重 kg'), ('rSized', 'REAL', '浆纱干重 kg'),
         ('rSize', 'REAL', '浆料耗用 kg'), ('rMoist', 'REAL', '浆纱回潮率 %')],
    outs=[('rAddOn', 'REAL', '上浆率 %'), ('rEff', 'REAL', '浆料利用率 %'),
          ('rDry', 'REAL', '折干浆纱重 kg'), ('bOk', 'BOOL', '上浆率是否在工艺带')],
    locs=[],
    body="""
    rAddOn := 0.0;                               // 上浆率清零
    rEff := 0.0;                                 // 利用率清零
    rDry := 0.0;                                 // 折干重清零
    bOk := FALSE;                                // 默认不在带内
    IF rGreige <= 0.0 THEN                       // 原纱干重非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rSized <= rGreige THEN                    // 未增重
        RETURN;                                  // 上浆率不可算
    END_IF;
    IF rSize <= 0.0 THEN                         // 浆料耗用非正
        RETURN;                                  // 无法算利用率
    END_IF;
    IF (rMoist < 0.0) OR (rMoist >= 100.0) THEN  // 回潮率越界
        RETURN;                                  // 参数非法
    END_IF;
    rDry := rSized / (1.0 + rMoist / 100.0);     // 按回潮率折算干重
    rAddOn := (rSized - rGreige) / rGreige * 100.0;  // 干对干上浆率
    rEff := (rSized - rGreige) / rSize * 100.0;  // 上浆量与浆料耗用比
    IF (rAddOn >= 6.0) AND (rAddOn <= 14.0) THEN // 梭织上浆工艺带
        bOk := TRUE;                             // 在带内
    END_IF;
    {F} := rAddOn;                               // 返回上浆率
""",
    py="0.0 if (rGreige<=0.0 or rSized<=rGreige or rSize<=0.0 or rMoist<0.0 or rMoist>=100.0) else (rSized-rGreige)/rGreige*100.0",
    ret="REAL",
)

# ---- c13 鞋底硫化：Arrhenius 等效硫化时间
FM.FAMS['c13'] = dict(
    ins=[('rTact', 'REAL', '实际硫化温度 ℃'), ('rTref', 'REAL', '参考温度 ℃'),
         ('rTime', 'REAL', '实际受热时间 min'), ('rEa', 'REAL', '表观活化能 kJ/mol'),
         ('rTmin', 'REAL', '正硫化目标时间 min')],
    outs=[('rShift', 'REAL', '等效时间倍率'), ('rTeq', 'REAL', '等效硫化时间 min'),
          ('rMargin', 'REAL', '时间裕量 min'), ('bOk', 'BOOL', '是否达到正硫化')],
    locs=[],
    body="""
    rShift := 0.0;                               // 倍率清零
    rTeq := 0.0;                                 // 等效时间清零
    rMargin := 0.0;                              // 裕量清零
    bOk := FALSE;                                // 默认未达正硫化
    IF rTact <= 0.0 THEN                         // 温度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTref <= 0.0 THEN                         // 参考温度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTime <= 0.0 THEN                         // 时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rEa <= 0.0 THEN                           // 活化能非正
        RETURN;                                  // 无法算倍率
    END_IF;
    rShift := EXP(rEa * 1000.0 / 8.314          // Arrhenius 位移因子
              * (1.0 / (rTref + 273.15) - 1.0 / (rTact + 273.15)));
    rTeq := rTime * rShift;                      // 折参考温度的等效时间
    rMargin := rTeq - rTmin;                     // 相对正硫化目标
    IF rMargin >= 0.0 THEN                       // 达到或超过目标
        bOk := TRUE;                             // 正硫化
    END_IF;
    {F} := rTeq;                                 // 返回等效硫化时间
""",
    py="0.0 if (rTact<=0.0 or rTref<=0.0 or rTime<=0.0 or rEa<=0.0) else rTime*math.exp(rEa*1000.0/8.314*(1.0/(rTref+273.15)-1.0/(rTact+273.15)))",
    ret="REAL",
)

# ---- c14 搅拌摩擦焊：主轴功率与单位长度热输入
FM.FAMS["c14"] = dict(
    ins=[('rN', 'REAL', '主轴转速 rpm'), ('rTq', 'REAL', '主轴扭矩 N·m'),
         ('rV', 'REAL', '焊接速度 mm/min')],
    outs=[('rPower', 'REAL', '主轴功率 kW'), ('rQ', 'REAL', '热输入 J/mm'),
          ('rQk', 'REAL', '热输入 kJ/mm'), ('bOk', 'BOOL', '热输入是否在工艺带')],
    locs=[],
    body="""
    rPower := 0.0;                                // 功率清零
    rQ := 0.0;                                    // 热输入清零
    rQk := 0.0;                                   // 千焦热输入清零
    bOk := FALSE;                                 // 默认不在带内
    IF rN <= 0.0 THEN                             // 转速非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTq <= 0.0 THEN                            // 扭矩非正
        RETURN;                                   // 无法算功率
    END_IF;
    IF rV <= 0.0 THEN                             // 焊速非正
        RETURN;                                   // 无法算热输入
    END_IF;
    rPower := 6.28318531 * rN * rTq / 60.0 / 1000.0;  // P=2πnT/60，W→kW
    rQ := rPower * 1000.0 / (rV / 60.0);          // 功率/焊接速度，J/mm
    rQk := rQ / 1000.0;                           // 折 kJ/mm
    IF (rQk >= 0.5) AND (rQk <= 3.0) THEN          // 铝合金 FSW 常用热输入带
        bOk := TRUE;                              // 在带内
    END_IF;
    {F} := rQ;                                    // 返回热输入
""",
    py="0.0 if (rN<=0.0 or rTq<=0.0 or rV<=0.0) else 6.28318531*rN*rTq/60.0/1000.0*1000.0/(rV/60.0)",
    ret="REAL",
)

ITEMS = [
    ("c01", "FC_DL_PenstockWaterHammerCalc", "DL_Process", "FUNCTION",
     "压力钢管水锤升压：按 Joukowsky 式 Δp=ρ·a·Δv 由波速、密度与流速变化求阀门处升压，"
     "叠加静水压力得最大压力与升压倍数，倍数超 2.5 即判需延长关闭时间或设调压井，用于水电引水系统过渡过程校核。",
     ["电力", "压力钢管", "水锤", "波速", "water hammer", "joukowsky"],
     dict(rRho=1000.0, rA=1100.0, rV0=1.2, rV1=0.0, rPs=1.2)),
    ("c02", "FC_DL_OverheadLineSagCalc", "DL_Process", "FUNCTION",
     "架空线路弧垂与对地净空：按抛物线近似式 f=g·l²/(8σ) 由比载、代表档距与水平应力求弧垂，"
     "挂点高度减弧垂得最低点对地高度并与规程净空比较，不足即判需收紧放线张力或加高杆塔。",
     ["电力", "架空线", "弧垂", "档距", "sag", "overhead line"],
     dict(rG=0.0328, rL=350.0, rSigma=60.0, rHmin=14.0, rClear=7.0)),
    ("c03", "FC_DL_AlkylationAcidConsumptionCalc", "DL_Process", "FUNCTION",
     "硫酸烷基化烷烯比与吨烷油酸耗：烷烯比取异丁烷循环与烯烃进料之比，烷油收率对总进料计，"
     "新鲜酸补充量折吨烷油酸耗，收率超 100 % 或酸耗超 80 kg/t 判物料计量或酸系统异常。",
     ["炼油", "烷基化", "酸耗", "烷烯比", "alkylation", "sulfuric"],
     dict(rOlefin=20.0, rIso=180.0, rAlkyl=190.0, rAcid=2850.0)),
    ("c04", "FC_DL_LithoDepthOfFocusCalc", "DL_Process", "FUNCTION",
     "光刻曝光焦深与曝光时间：焦深按 Rayleigh 式 k2·λ/NA² 计算，分辨率按 k1=0.5 给出，"
     "曝光时间由剂量除以光强折算，焦深低于 40 nm 即判该数值孔径/波长组合不可用于量产层。",
     ["半导体", "光刻", "焦深", "数值孔径", "lithography", "numerical aperture"],
     dict(rLambda=193.0, rNA=1.35, rK2=0.5, rDose=30.0, rI=100.0)),
    ("c05", "FC_DL_EtchRateSelectivityCalc", "DL_Process", "FUNCTION",
     "干法刻蚀速率与对掩膜选择比：由膜层前后厚度与刻蚀时间求 nm/min 速率，掩膜损失同法折算，"
     "两者之比即选择比，低于 5 判掩膜被过早消耗，用于刻蚀终点与气体配比联调。",
     ["半导体", "刻蚀", "选择比", "刻蚀速率", "etch", "selectivity"],
     dict(rThk0=500.0, rThk1=380.0, rT=60.0, rMask0=200.0, rMask1=192.0)),
    ("c06", "FC_DL_PcbDrillStackCountCalc", "DL_Process", "FUNCTION",
     "PCB 数控钻孔叠板数：先按钻机最大叠厚取整得板数，再按允许长径比收窄，取两者较小值并给实际叠厚；"
     "板厚与孔径比过高时叠板数降至 1 甚至 0，用于钻程序编排与断针预防。",
     ["半导体", "钻孔叠板", "长径比", "数控钻", "drill stack", "aspect ratio"],
     dict(rThk=1.6, rHole=0.3, rMaxStack=12.0, rAspectMax=12.0)),
    ("c07", "FC_DL_LcdOdfDropVolumeCalc", "DL_Device", "FUNCTION",
     "液晶滴下（ODF）单滴体积与整板液晶量：单滴体积按盒厚×像素面积÷滴点数折算并以 1 pL=1000 um3 换算，"
     "整板液晶量按密度折算质量，用于滴下泵吐出量与盒厚均匀性联动。",
     ["显示", "液晶滴下", "盒厚", "odf", "cell gap", "drop volume"],
     dict(rGap=3.5, rPixW=100.0, rPixH=300.0, rCount=4.0, rDensity=1.0)),
    ("c08", "FC_DL_InvestmentShellBuildCalc", "DL_Process", "FUNCTION",
     "熔模铸造型壳厚度与最少涂层次数：壳厚按层数×（粘结膜厚+撒砂增量）累加，所需层数按工艺最小壳厚"
     "向上取整，壳厚裕量为负即判层数不足，用于制壳线撒砂与干燥节拍设定。",
     ["铸造", "熔模", "型壳", "制壳", "investment casting", "shell"],
     dict(rLayer=6.0, rPerLayer=0.6, rStucco=0.4, rReqMin=5.0)),
    ("c09", "FC_DL_SandCastPourTimeCalc", "DL_Process", "FUNCTION",
     "砂型铸造浇注时间与浇注速度校核：浇注时间按经验式 k·√G 估算，所需平均浇注速度由总重除以时间得出，"
     "实际浇注速度不足即判浇不足风险，并给出铸件液面上升速度供最小壁厚校核。",
     ["铸造", "砂型", "浇注时间", "浇注速度", "sand casting", "pouring"],
     dict(rWeight=200.0, rCoef=1.8, rRate=12.0, rThkMin=20.0)),
    ("c10", "FC_DL_ColdDrawForceCalc", "DL_Process", "FUNCTION",
     "冷拔钢管减面率与拔制力：按环断面积求减面率，拔制力取变形功项 A1·σ·ln(A0/A1) 乘模角摩擦项"
     "（1+μ·cotα），减面率超 35 % 判需中间退火，用于拔机吨位选型与道次分配。",
     ["冶金", "冷拔", "钢管", "拔制力", "cold drawing", "tube"],
     dict(rD0=50.0, rS0=5.0, rD1=42.0, rS1=4.0, rSigma=500.0, rMu=0.08, rAlpha=12.0)),
    ("c11", "FC_DL_MeltSpinDrawRatioCalc", "DL_Process", "FUNCTION",
     "熔融纺丝卷绕拉伸比与纤度互校：机械拉伸比取卷绕速度与吐出速度之比，纤度比按质量守恒取初生丝与"
     "成品纤度之比，两者偏差超 5 % 判计量泵或卷绕打滑，用于 POY/FDY 工艺卡边控制。",
     ["纺织", "熔融纺丝", "拉伸比", "纤度", "melt spinning", "draw ratio"],
     dict(rV1=3200.0, rV0=1000.0, rDen0=120.0, rDen1=37.5)),
    ("c12", "FC_DL_SizingAddOnCalc", "DL_Process", "FUNCTION",
     "浆纱上浆率与浆料利用率：上浆率按浆纱与原纱干重差除以原纱干重计算，浆料利用率取增重与浆料耗用之比，"
     "回潮率用于折算干重，上浆率落 6~14 % 带外即判浆槽浓度或压辊压力失准。",
     ["纺织", "浆纱", "上浆率", "织造", "sizing", "warp yarn"],
     dict(rGreige=1000.0, rSized=1080.0, rSize=95.0, rMoist=8.0)),
    ("c13", "FC_DL_VulcanizationEquivalentTimeCalc", "DL_Process", "FUNCTION",
     "鞋底硫化等效时间：按 Arrhenius 位移因子把实际温度与受热时间折算到参考温度（143 ℃）下的等效时间，"
     "与正硫化目标时间比较，等效时间不足即判欠硫，用于多段模压与连续硫化线节拍设定。",
     ["橡塑", "硫化", "等效时间", "阿伦尼乌斯", "vulcanization", "arrhenius"],
     dict(rTact=160.0, rTref=143.0, rTime=10.0, rEa=80.0, rTmin=12.0)),
    ("c14", "FC_DL_FrictionStirHeatInputCalc", "DL_Process", "FUNCTION",
     "搅拌摩擦焊热输入：主轴功率按 P=2πnT/60 由转速与扭矩求得，除以焊接速度得单位长度热输入 J/mm，"
     "热输入落 0.5~3.0 kJ/mm 之外即判转速扭矩失配或焊速不当（易产生隧道缺陷或过热软化）。",
     ["焊接", "搅拌摩擦焊", "固相连接", "搅拌头", "friction stir", "fs welding"],
     dict(rN=600.0, rTq=40.0, rV=200.0)),
]
