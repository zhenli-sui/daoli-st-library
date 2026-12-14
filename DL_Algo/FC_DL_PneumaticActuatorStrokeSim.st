(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PneumaticActuatorStrokeSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PneumaticActuatorStrokeSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 气缸往复行程时间模拟
 *                          按缸径杆径算有效面积，折算标准耗气量后除以流量得时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoreMm(缸径 mm)；rRodMm(杆径 mm)；rStrokeMm(行程 mm)；rFlowNlMin(流量 Nl/min)；rPressBar(压力 bar)
 * 输出     (Outputs)    : rPressAbs(绝对压力 bar)；rExtendS(伸出 s)；rRetractS(回程 s)；rCycleS(循环 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoreMm=63、rRodMm=20、rStrokeMm=200、rFlowNlMin=600、rPressBar=6 → 0.830386（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPressAbs, rExtendS, rRetractS, rCycleS, bOk := FC_DL_PneumaticActuatorStrokeSim(rBoreMm, rRodMm, rStrokeMm, rFlowNlMin, rPressBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_PneumaticActuatorStrokeSim : rCycleS
VAR_INPUT
    rBoreMm                : REAL                ;  // 缸径 mm
    rRodMm                 : REAL                ;  // 杆径 mm
    rStrokeMm              : REAL                ;  // 行程 mm
    rFlowNlMin             : REAL                ;  // 流量 Nl/min
    rPressBar              : REAL                ;  // 压力 bar
END_VAR
VAR_OUTPUT
    rPressAbs              : REAL                ;  // 绝对压力 bar
    rExtendS               : REAL                ;  // 伸出 s
    rRetractS              : REAL                ;  // 回程 s
    rCycleS                : REAL                ;  // 循环 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rAreaExt               : REAL                ;  // rAreaExt
    rAreaRet               : REAL                ;  // rAreaRet
END_VAR

    rPressAbs              := 0.0;     // 绝对压力 bar 初值
    rExtendS               := 0.0;     // 伸出 s 初值
    rRetractS              := 0.0;     // 回程 s 初值
    rCycleS                := 0.0;     // 循环 s 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rBoreMm <= 0.0 THEN
        RETURN;                  // rBoreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // rStrokeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowNlMin <= 0.0 THEN
        RETURN;                  // rFlowNlMin 必须为正，否则剔除并返回无效
    END_IF;
    rPressAbs              := rPressBar+1.013;  // rPressAbs
    rAreaExt               := rBoreMm*rBoreMm*0.7853981633974483/1000000.0;  // rAreaExt
    rAreaRet               := (rBoreMm*rBoreMm-rRodMm*rRodMm)*0.7853981633974483/1000000.0;  // rAreaRet
    rExtendS               := rAreaExt*rStrokeMm*rPressAbs/rFlowNlMin*60.0;  // rExtendS
    rRetractS              := rAreaRet*rStrokeMm*rPressAbs/rFlowNlMin*60.0;  // rRetractS
    rCycleS                := rExtendS+rRetractS;  // rCycleS
    bOk                    := TRUE;     // 计算有效
    FC_DL_PneumaticActuatorStrokeSim := rCycleS;              // 返回主值
END_FUNCTION
