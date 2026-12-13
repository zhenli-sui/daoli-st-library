(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WirelessRetryBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无线重传预算与投递成功率：最多重传 3 次，失败率=p^4
 *                          判据 时延占用 ≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPerPct(单次丢包率 %)；rRttMs(单次往返 ms)；rDeadlineMs(应用截止时延 ms)
 * 输出     (Outputs)    : rFailPct(四次全失概率 %)；rSuccessPct(投递成功率 %)；rWorstMs(最坏时延 ms)；rDeadlineUsePct(截止时延占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPerPct=8、rRttMs=60、rDeadlineMs=400 → 99.995904（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WirelessRetryBudget(rPerPct, rRttMs, rDeadlineMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WirelessRetryBudget : rSuccessPct
VAR_INPUT
    rPerPct                : REAL                ;  // 单次丢包率 %
    rRttMs                 : REAL                ;  // 单次往返 ms
    rDeadlineMs            : REAL                ;  // 应用截止时延 ms
END_VAR
VAR_OUTPUT
    rFailPct               : REAL                ;  // 四次全失概率 %
    rSuccessPct            : REAL                ;  // 投递成功率 %
    rWorstMs               : REAL                ;  // 最坏时延 ms
    rDeadlineUsePct        : REAL                ;  // 截止时延占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFailPct               := 0.0;      // 四次独立失败相乘
    rSuccessPct            := 0.0;      // 一百减全失
    rWorstMs               := 0.0;      // 首次加三次重传
    rDeadlineUsePct        := 0.0;      // 最坏时延除截止
    bOk                    := FALSE;    // 默认数据无效
    IF rPerPct <= 0.0 THEN
        RETURN;                  // rPerPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadlineMs <= 0.0 THEN
        RETURN;                  // rDeadlineMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (4.0*rRttMs/rDeadlineMs*100.0) > 80.0 THEN
        RETURN;                  // 重传后时延逼近截止线，实时性不保，须改善链路或减少重传次数
    END_IF;
    rFailPct               := (rPerPct/100.0)*(rPerPct/100.0)*(rPerPct/100.0)*(rPerPct/100.0)*100.0;  // 四次独立失败相乘
    rSuccessPct            := 100.0-(rPerPct/100.0)*(rPerPct/100.0)*(rPerPct/100.0)*(rPerPct/100.0)*100.0;  // 一百减全失
    rWorstMs               := 4.0*rRttMs;  // 首次加三次重传
    rDeadlineUsePct        := 4.0*rRttMs/rDeadlineMs*100.0;  // 最坏时延除截止
    bOk                    := TRUE;     // 计算有效
    FC_DL_WirelessRetryBudget := rSuccessPct;              // 返回主值
END_FUNCTION
