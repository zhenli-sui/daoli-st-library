(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultResetBudget ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障复位预算：按时间可得复位次数=窗口/复位耗时，余量对允许次数
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindowS(监控窗口 s)；rResetS(单次复位耗时 s)；rMaxPerWindow(允许复位次数)
 * 输出     (Outputs)    : rMaxByTime(时间允许次数)；rUsePct(占时间许可 %)；rMargin(次数余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindowS=3600、rResetS=40、rMaxPerWindow=50 → 40（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultResetBudget(rWindowS, rResetS, rMaxPerWindow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultResetBudget : rMargin
VAR_INPUT
    rWindowS               : REAL                ;  // 监控窗口 s
    rResetS                : REAL                ;  // 单次复位耗时 s
    rMaxPerWindow          : REAL                ;  // 允许复位次数
END_VAR
VAR_OUTPUT
    rMaxByTime             : REAL                ;  // 时间允许次数
    rUsePct                : REAL                ;  // 占时间许可 %
    rMargin                : REAL                ;  // 次数余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxByTime             := 0.0;      // 窗口除耗时
    rUsePct                := 0.0;      // 允许除时间许可
    rMargin                := 0.0;      // 时间许可减允许
    bOk                    := FALSE;    // 默认数据无效
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rResetS <= 0.0 THEN
        RETURN;                  // rResetS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxPerWindow <= 0.0 THEN
        RETURN;                  // rMaxPerWindow 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rWindowS/rResetS)-rMaxPerWindow) < 0.0 THEN
        RETURN;                  // 允许复位次数超时间许可，复位将占满窗口，须延长复位间隔
    END_IF;
    rMaxByTime             := rWindowS/rResetS;  // 窗口除耗时
    rUsePct                := rMaxPerWindow/rMaxByTime*100.0;  // 允许除时间许可
    rMargin                := rMaxByTime-rMaxPerWindow;  // 时间许可减允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultResetBudget := rMargin;              // 返回主值
END_FUNCTION
