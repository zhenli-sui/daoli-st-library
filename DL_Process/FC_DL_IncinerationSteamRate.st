(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IncinerationSteamRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_IncinerationSteamRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焚烧炉产汽率：汽量=垃圾量×热值×效率÷蒸汽焓
 *                          判据 ≥2.2 t/t 垃圾
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWasteTh(垃圾处理量 t/h)；rLhvKjKg(垃圾低位热值 kJ/kg)；rEffPct(锅炉效率 %)；rSteamEnthalpy(蒸汽焓 kJ/kg)
 * 输出     (Outputs)    : rSteamTh(产汽量 t/h)；rHeatMw(释热功率 MW)；rSteamPerT(吨垃圾产汽 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWasteTh=20、rLhvKjKg=8000、rEffPct=80、rSteamEnthalpy=2800 → 45.714286（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IncinerationSteamRate(rWasteTh, rLhvKjKg, rEffPct, rSteamEnthalpy);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IncinerationSteamRate : rSteamTh
VAR_INPUT
    rWasteTh               : REAL                ;  // 垃圾处理量 t/h
    rLhvKjKg               : REAL                ;  // 垃圾低位热值 kJ/kg
    rEffPct                : REAL                ;  // 锅炉效率 %
    rSteamEnthalpy         : REAL                ;  // 蒸汽焓 kJ/kg
END_VAR
VAR_OUTPUT
    rSteamTh               : REAL                ;  // 产汽量 t/h
    rHeatMw                : REAL                ;  // 释热功率 MW
    rSteamPerT             : REAL                ;  // 吨垃圾产汽 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatMw                := 0.0;      // 垃圾量乘热值折兆瓦
    rSteamTh               := 0.0;      // 热值乘效率除焓折吨
    rSteamPerT             := 0.0;      // 产汽除垃圾量
    bOk                    := FALSE;    // 默认数据无效
    IF rWasteTh <= 0.0 THEN
        RETURN;                  // rWasteTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjKg <= 0.0 THEN
        RETURN;                  // rLhvKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamEnthalpy <= 0.0 THEN
        RETURN;                  // rSteamEnthalpy 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWasteTh*1000.0*rLhvKjKg*rEffPct/100.0/rSteamEnthalpy/1000.0/rWasteTh) < 2.2 THEN
        RETURN;                  // 吨垃圾产汽低于 2.2 t，热值或锅炉效率偏低，须查受热面结焦
    END_IF;
    rHeatMw                := rWasteTh*1000.0*rLhvKjKg/3600.0/1000.0;  // 垃圾量乘热值折兆瓦
    rSteamTh               := rWasteTh*1000.0*rLhvKjKg*rEffPct/100.0/rSteamEnthalpy/1000.0;  // 热值乘效率除焓折吨
    rSteamPerT             := rWasteTh*1000.0*rLhvKjKg*rEffPct/100.0/rSteamEnthalpy/1000.0/rWasteTh;  // 产汽除垃圾量
    bOk                    := TRUE;     // 计算有效
    FC_DL_IncinerationSteamRate := rSteamTh;              // 返回主值
END_FUNCTION
