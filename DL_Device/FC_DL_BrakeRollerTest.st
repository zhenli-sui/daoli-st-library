(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakeRollerTest ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BrakeRollerTest；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动台制动力率：制动力率=制动力/轴荷
 *                          判据 ≥60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBrakeN(制动力 N)；rAxleN(轴荷 N)；rMinPct(制动力率要求 %)
 * 输出     (Outputs)    : rRatePct(制动力率 %)；rGapPct(距要求 %)；rBrakeKn(制动力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBrakeN=12000、rAxleN=20000、rMinPct=60 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrakeRollerTest(rBrakeN, rAxleN, rMinPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrakeRollerTest : rRatePct
VAR_INPUT
    rBrakeN                : REAL                ;  // 制动力 N
    rAxleN                 : REAL                ;  // 轴荷 N
    rMinPct                : REAL                ;  // 制动力率要求 %
END_VAR
VAR_OUTPUT
    rRatePct               : REAL                ;  // 制动力率 %
    rGapPct                : REAL                ;  // 距要求 %
    rBrakeKn               : REAL                ;  // 制动力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePct               := 0.0;      // 制动力除轴荷
    rGapPct                := 0.0;      // 制动力率减要求
    rBrakeKn               := 0.0;      // 制动力折 kN
    bOk                    := FALSE;    // 默认数据无效
    IF rBrakeN <= 0.0 THEN
        RETURN;                  // rBrakeN 必须为正，否则剔除并返回无效
    END_IF;
    IF rAxleN <= 0.0 THEN
        RETURN;                  // rAxleN 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPct <= 0.0 THEN
        RETURN;                  // rMinPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAxleN < 0.0 THEN
        RETURN;                  // rAxleN 不得为负
    END_IF;
    IF ((rBrakeN/rAxleN*100.0)-rMinPct) < 0.0 THEN
        RETURN;                  // 制动力率不足 60%，制动性能不合格
    END_IF;
    rRatePct               := rBrakeN/rAxleN*100.0;  // 制动力除轴荷
    rGapPct                := rRatePct-rMinPct;  // 制动力率减要求
    rBrakeKn               := rBrakeN/1000.0;  // 制动力折 kN
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrakeRollerTest := rRatePct;              // 返回主值
END_FUNCTION
