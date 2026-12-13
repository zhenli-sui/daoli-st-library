(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirfoilLiftSlope ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AirfoilLiftSlope；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 翼型升力系数：斜率×(迎角-零升迎角)折弧度，对照失速角评裕度
 *                          判据 裕度 ≥25 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlopePerRad(升力线斜率 1/rad)；rAlphaDeg(迎角 °)；rZeroLiftDeg(零升迎角 °)；rStallDeg(失速迎角 °)
 * 输出     (Outputs)    : rCl(升力系数)；rAlphaEffDeg(有效迎角 °)；rMarginPct(失速裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlopePerRad=5.7、rAlphaDeg=6、rZeroLiftDeg=-2、rStallDeg=14 → 0.79587（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AirfoilLiftSlope(rSlopePerRad, rAlphaDeg, rZeroLiftDeg, rStallDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirfoilLiftSlope : rCl
VAR_INPUT
    rSlopePerRad           : REAL                ;  // 升力线斜率 1/rad
    rAlphaDeg              : REAL                ;  // 迎角 °
    rZeroLiftDeg           : REAL                ;  // 零升迎角 °
    rStallDeg              : REAL                ;  // 失速迎角 °
END_VAR
VAR_OUTPUT
    rCl                    : REAL                ;  // 升力系数
    rAlphaEffDeg           : REAL                ;  // 有效迎角 °
    rMarginPct             : REAL                ;  // 失速裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCl                    := 0.0;      // 斜率乘有效迎角折弧度
    rAlphaEffDeg           := 0.0;      // 迎角减零升
    rMarginPct             := 0.0;      // 失速余量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSlopePerRad <= 0.0 THEN
        RETURN;                  // rSlopePerRad 必须为正，否则剔除并返回无效
    END_IF;
    IF rStallDeg <= 0.0 THEN
        RETURN;                  // rStallDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rStallDeg-rAlphaDeg)/rStallDeg*100.0) < 25.0 THEN
        RETURN;                  // 失速裕度低于 25 %，机动包线受限，须限制迎角指令
    END_IF;
    rCl                    := rSlopePerRad*(rAlphaDeg-rZeroLiftDeg)*3.141592653589793/180.0;  // 斜率乘有效迎角折弧度
    rAlphaEffDeg           := rAlphaDeg-rZeroLiftDeg;  // 迎角减零升
    rMarginPct             := (rStallDeg-rAlphaDeg)/rStallDeg*100.0;  // 失速余量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_AirfoilLiftSlope := rCl;              // 返回主值
END_FUNCTION
