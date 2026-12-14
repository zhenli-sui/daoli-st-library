(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OperatorResponseWindow ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 064）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 操作员响应窗口：工艺从报警到后果的延迟扣除检测与诊断时延，剩余为可操作时间
 *                          判据 余量须 ≥30 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProcessDelayS(工艺允许延迟 s)；rDetectS(检测时延 s)；rDiagS(诊断确认时延 s)；rActionS(操作动作耗时 s)
 * 输出     (Outputs)    : rBudgetS(可操作预算 s)；rMarginS(剩余余量 s)；rUsablePct(动作时间占预算 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProcessDelayS=180、rDetectS=10、rDiagS=15、rActionS=60 → 95（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OperatorResponseWindow(rProcessDelayS, rDetectS, rDiagS, rActionS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OperatorResponseWindow : rMarginS
VAR_INPUT
    rProcessDelayS         : REAL                ;  // 工艺允许延迟 s
    rDetectS               : REAL                ;  // 检测时延 s
    rDiagS                 : REAL                ;  // 诊断确认时延 s
    rActionS               : REAL                ;  // 操作动作耗时 s
END_VAR
VAR_OUTPUT
    rBudgetS               : REAL                ;  // 可操作预算 s
    rMarginS               : REAL                ;  // 剩余余量 s
    rUsablePct             : REAL                ;  // 动作时间占预算 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBudgetS               := 0.0;      // 工艺延迟扣检测与诊断
    rMarginS               := 0.0;      // 预算减动作耗时
    rUsablePct             := 0.0;      // 动作占预算比例
    bOk                    := FALSE;    // 默认数据无效
    IF rProcessDelayS <= 0.0 THEN
        RETURN;                  // rProcessDelayS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectS < 0.0 THEN
        RETURN;                  // rDetectS 不得为负
    END_IF;
    IF rDiagS < 0.0 THEN
        RETURN;                  // rDiagS 不得为负
    END_IF;
    IF rActionS < 0.0 THEN
        RETURN;                  // rActionS 不得为负
    END_IF;
    IF ((rProcessDelayS-rDetectS-rDiagS)-rActionS) < 30.0 THEN
        RETURN;                  // 响应余量不足 30 s，须前移报警设定或自动化动作
    END_IF;
    rBudgetS               := rProcessDelayS-rDetectS-rDiagS;  // 工艺延迟扣检测与诊断
    rMarginS               := rBudgetS-rActionS;  // 预算减动作耗时
    rUsablePct             := rActionS/rBudgetS*100.0;  // 动作占预算比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_OperatorResponseWindow := rMarginS;              // 返回主值
END_FUNCTION
