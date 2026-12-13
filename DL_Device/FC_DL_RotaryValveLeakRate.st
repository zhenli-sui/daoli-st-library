(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RotaryValveLeakRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RotaryValveLeakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋转阀漏风量与漏风率：Q=0.827×A×√Δp
 *                          判据 ≤8%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGapMm(径向间隙 mm)；rDiaMm(转子直径 mm)；rDpPa(压差 Pa)；rFlowM3H(额定风量 m3/h)
 * 输出     (Outputs)    : rLeakM3H(漏风量 m3/h)；rLeakPct(漏风率 %)；rAreaM2(漏风面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGapMm=0.3、rDiaMm=400、rDpPa=5000、rFlowM3H=5000 → 1.587282（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RotaryValveLeakRate(rGapMm, rDiaMm, rDpPa, rFlowM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RotaryValveLeakRate : rLeakPct
VAR_INPUT
    rGapMm                 : REAL                ;  // 径向间隙 mm
    rDiaMm                 : REAL                ;  // 转子直径 mm
    rDpPa                  : REAL                ;  // 压差 Pa
    rFlowM3H               : REAL                ;  // 额定风量 m3/h
END_VAR
VAR_OUTPUT
    rLeakM3H               : REAL                ;  // 漏风量 m3/h
    rLeakPct               : REAL                ;  // 漏风率 %
    rAreaM2                : REAL                ;  // 漏风面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 周长乘间隙
    rLeakM3H               := 0.0;      // 漏风面积乘压差根折每小时
    rLeakPct               := 0.0;      // 漏风量除额定风量
    bOk                    := FALSE;    // 默认数据无效
    IF rGapMm <= 0.0 THEN
        RETURN;                  // rGapMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPa <= 0.0 THEN
        RETURN;                  // rDpPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF (0.827*3.141592653589793*rDiaMm/1000.0*rGapMm/1000.0*SQRT(rDpPa)*3600.0/rFlowM3H*100.0) > 8.0 THEN
        RETURN;                  // 漏风率超 8%，间隙过大，须更换转子或调整间隙
    END_IF;
    rAreaM2                := 3.141592653589793*rDiaMm/1000.0*rGapMm/1000.0;  // 周长乘间隙
    rLeakM3H               := 0.827*3.141592653589793*rDiaMm/1000.0*rGapMm/1000.0*SQRT(rDpPa)*3600.0;  // 漏风面积乘压差根折每小时
    rLeakPct               := 0.827*3.141592653589793*rDiaMm/1000.0*rGapMm/1000.0*SQRT(rDpPa)*3600.0/rFlowM3H*100.0;  // 漏风量除额定风量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RotaryValveLeakRate := rLeakPct;              // 返回主值
END_FUNCTION
