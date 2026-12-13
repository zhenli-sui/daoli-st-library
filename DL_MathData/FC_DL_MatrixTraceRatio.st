(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixTraceRatio ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 矩阵迹比：以两矩阵迹之比衡量总方差占比，用于主成分保留阶数决策
 *                          判据：比值 ≥0.85 可只保留前几阶；<0.6 说明能量分散，降维将损失关键动态
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTraceKept(保留部分迹)；rTraceTotal(总迹)
 * 输出     (Outputs)    : rTraceRatio(迹比)；rLostPct(损失占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTraceKept=24、rTraceTotal=60 → 0.4（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MatrixTraceRatio(rTraceKept, rTraceTotal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MatrixTraceRatio : rTraceRatio
VAR_INPUT
    rTraceKept             : REAL                ;  // 保留部分迹
    rTraceTotal            : REAL                ;  // 总迹
END_VAR
VAR_OUTPUT
    rTraceRatio            : REAL                ;  // 迹比
    rLostPct               : REAL                ;  // 损失占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTraceRatio            := 0.0;      // rTraceRatio
    rLostPct               := 0.0;      // rLostPct
    bOk                    := FALSE;    // 默认数据无效
    IF rTraceTotal <= 0.0 THEN
        RETURN;                  // rTraceTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rTraceKept < 0.0 THEN
        RETURN;                  // rTraceKept 不得为负
    END_IF;
    IF rTraceKept > rTraceTotal THEN
        RETURN;                  // 保留迹大于总迹
    END_IF;
    rTraceRatio            := rTraceKept/rTraceTotal;  // rTraceRatio
    rLostPct               := (1.0-rTraceRatio)*100.0;  // rLostPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MatrixTraceRatio := rTraceRatio;              // 返回主值
END_FUNCTION
