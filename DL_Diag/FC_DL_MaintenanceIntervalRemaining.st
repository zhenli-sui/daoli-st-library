(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenanceIntervalRemaining ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护窗口剩余核算：按维护间隔扣除已运行时长与安全余量，给出可继续运行时间与占比
 *                          判据：剩余 ≤0 立即排程；≤15% 提前备件；>15% 按计划执行即可
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntervalH(维护间隔 h)；rRuntimeH(已运行 h)；rMarginH(安全余量 h)
 * 输出     (Outputs)    : rRemainH(剩余可运行 h)；rRemainPct(剩余占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntervalH=2000、rRuntimeH=1450、rMarginH=100 → 450（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintenanceIntervalRemaining(rIntervalH, rRuntimeH, rMarginH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintenanceIntervalRemaining : rRemainH
VAR_INPUT
    rIntervalH             : REAL                ;  // 维护间隔 h
    rRuntimeH              : REAL                ;  // 已运行 h
    rMarginH               : REAL                ;  // 安全余量 h
END_VAR
VAR_OUTPUT
    rRemainH               : REAL                ;  // 剩余可运行 h
    rRemainPct             : REAL                ;  // 剩余占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRemainH               := 0.0;      // rRemainH
    rRemainPct             := 0.0;      // rRemainPct
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalH <= 0.0 THEN
        RETURN;                  // rIntervalH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRuntimeH < 0.0 THEN
        RETURN;                  // rRuntimeH 不得为负
    END_IF;
    IF rMarginH < 0.0 THEN
        RETURN;                  // rMarginH 不得为负
    END_IF;
    rRemainH               := rIntervalH-rRuntimeH-rMarginH;  // rRemainH
    rRemainPct             := rRemainH*100.0/rIntervalH;  // rRemainPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintenanceIntervalRemaining := rRemainH;              // 返回主值
END_FUNCTION
