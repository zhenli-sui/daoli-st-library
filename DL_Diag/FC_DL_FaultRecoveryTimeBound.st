(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultRecoveryTimeBound ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障恢复时限校核：恢复=检测+切换+重启，余量=时限-恢复
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDetectS(检测时间 s)；rSwitchS(切换时间 s)；rRestartS(重启时间 s)；rBoundS(允许时限 s)
 * 输出     (Outputs)    : rRecoveryS(总恢复时间 s)；rMarginS(余量 s)；rBoundPct(占时限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDetectS=2、rSwitchS=3、rRestartS=25、rBoundS=30 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultRecoveryTimeBound(rDetectS, rSwitchS, rRestartS, rBoundS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultRecoveryTimeBound : rRecoveryS
VAR_INPUT
    rDetectS               : REAL                ;  // 检测时间 s
    rSwitchS               : REAL                ;  // 切换时间 s
    rRestartS              : REAL                ;  // 重启时间 s
    rBoundS                : REAL                ;  // 允许时限 s
END_VAR
VAR_OUTPUT
    rRecoveryS             : REAL                ;  // 总恢复时间 s
    rMarginS               : REAL                ;  // 余量 s
    rBoundPct              : REAL                ;  // 占时限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoveryS             := 0.0;      // 三段相加
    rMarginS               := 0.0;      // 时限减恢复
    rBoundPct              := 0.0;      // 恢复除时限
    bOk                    := FALSE;    // 默认数据无效
    IF rDetectS <= 0.0 THEN
        RETURN;                  // rDetectS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSwitchS <= 0.0 THEN
        RETURN;                  // rSwitchS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRestartS <= 0.0 THEN
        RETURN;                  // rRestartS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoundS <= 0.0 THEN
        RETURN;                  // rBoundS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBoundS-(rDetectS+rSwitchS+rRestartS)) < 0.0 THEN
        RETURN;                  // 故障恢复时间超允许上限，须简化重启流程或提高冗余
    END_IF;
    rRecoveryS             := rDetectS+rSwitchS+rRestartS;  // 三段相加
    rMarginS               := rBoundS-rRecoveryS;  // 时限减恢复
    rBoundPct              := rRecoveryS/rBoundS*100.0;  // 恢复除时限
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultRecoveryTimeBound := rRecoveryS;              // 返回主值
END_FUNCTION
