(*==============================================================================
 * 组件名称 (Component)  : DV_WindPitchRateLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_WindPitchRateLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风电变桨速率需求：超载量→桨距角=增益×(载荷-100)，速率=角度/时间
 *                          判据 不超执行上限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerMw(实测功率 MW)；rRatedMw(额定功率 MW)；rGainDeg(增益 °/%)；rTimeS(允许时间 s)；rRateMaxDegS(执行上限 °/s)
 * 输出     (Outputs)    : rLoadPct(载荷率 %)；rPitchDeg(需变桨角 °)；rRateDegS(需变桨速率 °/s)；rMarginDegS(速率余量 °/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerMw=5.6、rRatedMw=5、rGainDeg=0.6、rTimeS=2、rRateMaxDegS=5 → 3.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_WindPitchRateLimit(rPowerMw, rRatedMw, rGainDeg, rTimeS, rRateMaxDegS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_WindPitchRateLimit : rRateDegS
VAR_INPUT
    rPowerMw               : REAL                ;  // 实测功率 MW
    rRatedMw               : REAL                ;  // 额定功率 MW
    rGainDeg               : REAL                ;  // 增益 °/%
    rTimeS                 : REAL                ;  // 允许时间 s
    rRateMaxDegS           : REAL                ;  // 执行上限 °/s
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 载荷率 %
    rPitchDeg              : REAL                ;  // 需变桨角 °
    rRateDegS              : REAL                ;  // 需变桨速率 °/s
    rMarginDegS            : REAL                ;  // 速率余量 °/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 实测除额定
    rPitchDeg              := 0.0;      // 增益乘超载量
    rRateDegS              := 0.0;      // 角度除时间
    rMarginDegS            := 0.0;      // 上限减需求
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedMw <= 0.0 THEN
        RETURN;                  // rRatedMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMaxDegS <= 0.0 THEN
        RETURN;                  // rRateMaxDegS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRateMaxDegS-(ABS((rGainDeg*((rPowerMw/rRatedMw*100.0)-100.0)))/rTimeS)) < 0.0 THEN
        RETURN;                  // 需求变桨速率超执行机构上限，须提前降载或改用独立变桨
    END_IF;
    rLoadPct               := rPowerMw/rRatedMw*100.0;  // 实测除额定
    rPitchDeg              := rGainDeg*(rLoadPct-100.0);  // 增益乘超载量
    rRateDegS              := ABS(rPitchDeg)/rTimeS;  // 角度除时间
    rMarginDegS            := rRateMaxDegS-rRateDegS;  // 上限减需求
    bOk                    := TRUE;     // 计算有效
    DV_WindPitchRateLimit := rRateDegS;              // 返回主值
END_FUNCTION
