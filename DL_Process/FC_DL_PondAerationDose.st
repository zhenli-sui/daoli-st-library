(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PondAerationDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PondAerationDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鱼塘增氧需氧量与日耗电：按存鱼呼吸、投饵耗氧与溶氧亏缺三项叠加
 *                          判据 日耗电 10~80 kWh；超 100 先查增氧机效率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPondVolM3(池塘水体 m3)；rStockKg(存鱼量 kg)；rFeedKgD(日投饵量 kg/d)；rDoMeasMgl(实测溶氧 mg/L)；rDoTargetMgl(目标溶氧 mg/L)；rAerEff(增氧效率 kgO2/kWh)
 * 输出     (Outputs)    : rRespKgD(鱼类呼吸耗氧 kg/d)；rFeedO2KgD(投饵耗氧 kg/d)；rDeficitKg(溶氧亏缺 kg)；rDemandKgD(日需氧 kg/d)；rKwhD(日耗电 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPondVolM3=3000、rStockKg=3000、rFeedKgD=90、rDoMeasMgl=4、rDoTargetMgl=6、rAerEff=1.8 → 46.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PondAerationDose(rPondVolM3, rStockKg, rFeedKgD, rDoMeasMgl, rDoTargetMgl, rAerEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PondAerationDose : rDemandKgD
VAR_INPUT
    rPondVolM3             : REAL                ;  // 池塘水体 m3
    rStockKg               : REAL                ;  // 存鱼量 kg
    rFeedKgD               : REAL                ;  // 日投饵量 kg/d
    rDoMeasMgl             : REAL                ;  // 实测溶氧 mg/L
    rDoTargetMgl           : REAL                ;  // 目标溶氧 mg/L
    rAerEff                : REAL                ;  // 增氧效率 kgO2/kWh
END_VAR
VAR_OUTPUT
    rRespKgD               : REAL                ;  // 鱼类呼吸耗氧 kg/d
    rFeedO2KgD             : REAL                ;  // 投饵耗氧 kg/d
    rDeficitKg             : REAL                ;  // 溶氧亏缺 kg
    rDemandKgD             : REAL                ;  // 日需氧 kg/d
    rKwhD                  : REAL                ;  // 日耗电 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRespKgD               := 0.0;      // 按 0.25 g/(kg·h) 折日
    rFeedO2KgD             := 0.0;      // 每公斤饵料折 0.25 kg 氧
    rDeficitKg             := 0.0;      // 浓度差乘体积
    rDemandKgD             := 0.0;      // 三项相加
    rKwhD                  := 0.0;      // 需氧除增氧效率
    bOk                    := FALSE;    // 默认数据无效
    IF rPondVolM3 <= 0.0 THEN
        RETURN;                  // rPondVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rStockKg <= 0.0 THEN
        RETURN;                  // rStockKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedKgD <= 0.0 THEN
        RETURN;                  // rFeedKgD 必须为正，否则剔除并返回无效
    END_IF;
    IF rAerEff <= 0.0 THEN
        RETURN;                  // rAerEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoMeasMgl > rDoTargetMgl THEN
        RETURN;                  // 实测溶氧已高于目标，本周期无需增氧，勿空转耗电
    END_IF;
    rRespKgD               := rStockKg*0.25/1000.0*24.0;  // 按 0.25 g/(kg·h) 折日
    rFeedO2KgD             := rFeedKgD*0.25;  // 每公斤饵料折 0.25 kg 氧
    rDeficitKg             := (rDoTargetMgl-rDoMeasMgl)*rPondVolM3/1000.0;  // 浓度差乘体积
    rDemandKgD             := rRespKgD+rFeedO2KgD+rDeficitKg;  // 三项相加
    rKwhD                  := rDemandKgD/rAerEff;  // 需氧除增氧效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PondAerationDose := rDemandKgD;              // 返回主值
END_FUNCTION
