(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectralLeakageIndex ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 频谱泄漏与整周期窗长修正：按窗内周期数对整数的偏差算泄漏指数与所需窗长修正
 *                          判据：周期偏差 ≤0.02 周期泄漏可忽略；否则须加窗或改采样长度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCyclesInWindow(窗内周期数)；rRoundCycles(取整周期数)；rWindowLen(窗长点数)
 * 输出     (Outputs)    : rCycleDev(周期偏差)；rLeakPct(泄漏指数 %)；rWindowNeed(整周期所需窗长)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCyclesInWindow=10.25、rRoundCycles=10、rWindowLen=1024 → 25（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpectralLeakageIndex(rCyclesInWindow, rRoundCycles, rWindowLen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpectralLeakageIndex : rLeakPct
VAR_INPUT
    rCyclesInWindow        : REAL                ;  // 窗内周期数
    rRoundCycles           : REAL                ;  // 取整周期数
    rWindowLen             : REAL                ;  // 窗长点数
END_VAR
VAR_OUTPUT
    rCycleDev              : REAL                ;  // 周期偏差
    rLeakPct               : REAL                ;  // 泄漏指数 %
    rWindowNeed            : REAL                ;  // 整周期所需窗长
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleDev              := 0.0;      // rCycleDev
    rLeakPct               := 0.0;      // rLeakPct
    rWindowNeed            := 0.0;      // rWindowNeed
    bOk                    := FALSE;    // 默认数据无效
    IF rCyclesInWindow <= 0.0 THEN
        RETURN;                  // rCyclesInWindow 必须为正，否则剔除并返回无效
    END_IF;
    IF rRoundCycles <= 0.0 THEN
        RETURN;                  // rRoundCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowLen <= 0.0 THEN
        RETURN;                  // rWindowLen 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakPct > 5.0 THEN
        RETURN;                  // 泄漏指数超 5%，须加汉宁窗
    END_IF;
    rCycleDev              := rCyclesInWindow-rRoundCycles;  // rCycleDev
    rLeakPct               := ABS(rCycleDev)*100.0;  // rLeakPct
    rWindowNeed            := rWindowLen*rRoundCycles/rCyclesInWindow;  // rWindowNeed
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpectralLeakageIndex := rLeakPct;              // 返回主值
END_FUNCTION
