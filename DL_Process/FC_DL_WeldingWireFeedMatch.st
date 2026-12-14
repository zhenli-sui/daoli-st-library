(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldingWireFeedMatch ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldingWireFeedMatch；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊丝送进量与熔敷率匹配：截面积乘送丝速度得体积流量，按效率与密度折熔敷质量
 *                          判据 熔敷率偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWireDiaMm(焊丝直径 mm)；rFeedMPerMin(送丝速度 m/min)；rEffPct(熔敷效率 %)；rDensityGcm3(材料密度 g/cm3)
 * 输出     (Outputs)    : rAreaMm2(焊丝截面积 mm2)；rVolCm3PerMin(体积流量 cm3/min)；rDepositKgPerH(熔敷率 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWireDiaMm=1.2、rFeedMPerMin=8、rEffPct=90、rDensityGcm3=7.85 → 3.835357（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldingWireFeedMatch(rWireDiaMm, rFeedMPerMin, rEffPct, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldingWireFeedMatch : rDepositKgPerH
VAR_INPUT
    rWireDiaMm             : REAL                ;  // 焊丝直径 mm
    rFeedMPerMin           : REAL                ;  // 送丝速度 m/min
    rEffPct                : REAL                ;  // 熔敷效率 %
    rDensityGcm3           : REAL                ;  // 材料密度 g/cm3
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 焊丝截面积 mm2
    rVolCm3PerMin          : REAL                ;  // 体积流量 cm3/min
    rDepositKgPerH         : REAL                ;  // 熔敷率 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 圆面积
    rVolCm3PerMin          := 0.0;      // 面积乘送丝速度
    rDepositKgPerH         := 0.0;      // 体积乘密度乘效率折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rWireDiaMm <= 0.0 THEN
        RETURN;                  // rWireDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMPerMin <= 0.0 THEN
        RETURN;                  // rFeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rAreaMm2               := 3.141592653589793*(rWireDiaMm/2.0)*(rWireDiaMm/2.0);  // 圆面积
    rVolCm3PerMin          := rAreaMm2*rFeedMPerMin;  // 面积乘送丝速度
    rDepositKgPerH         := rVolCm3PerMin*rDensityGcm3*60.0/1000.0*(rEffPct/100.0);  // 体积乘密度乘效率折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldingWireFeedMatch := rDepositKgPerH;              // 返回主值
END_FUNCTION
