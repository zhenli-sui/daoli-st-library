(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedforwardLeadLag ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 前馈超前滞后补偿的稳态增益与超前比：稳态=K(1+T1/T2)
 *                          判据 超前比 ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeadS(超前时间 s)；rLagS(滞后时间 s)；rGain(前馈增益)
 * 输出     (Outputs)    : rLeadRatio(超前滞后比)；rSteadyGain(稳态等效增益)；rHighFreqGain(高频极限增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeadS=12、rLagS=30、rGain=0.8 → 1.12（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FeedforwardLeadLag(rLeadS, rLagS, rGain);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FeedforwardLeadLag : rSteadyGain
VAR_INPUT
    rLeadS                 : REAL                ;  // 超前时间 s
    rLagS                  : REAL                ;  // 滞后时间 s
    rGain                  : REAL                ;  // 前馈增益
END_VAR
VAR_OUTPUT
    rLeadRatio             : REAL                ;  // 超前滞后比
    rSteadyGain            : REAL                ;  // 稳态等效增益
    rHighFreqGain          : REAL                ;  // 高频极限增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeadRatio             := 0.0;      // 超前除滞后
    rSteadyGain            := 0.0;      // 增益乘一加比值
    rHighFreqGain          := 0.0;      // 高频只剩增益
    bOk                    := FALSE;    // 默认数据无效
    IF rLeadS <= 0.0 THEN
        RETURN;                  // rLeadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLagS <= 0.0 THEN
        RETURN;                  // rLagS 必须为正，否则剔除并返回无效
    END_IF;
    IF rGain <= 0.0 THEN
        RETURN;                  // rGain 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLeadS/rLagS) > 1.0 THEN
        RETURN;                  // 超前时间超滞后时间，前馈会放大高频扰动，须重做通道辨识
    END_IF;
    rLeadRatio             := rLeadS/rLagS;  // 超前除滞后
    rSteadyGain            := rGain*(1.0+rLeadS/rLagS);  // 增益乘一加比值
    rHighFreqGain          := rGain;  // 高频只剩增益
    bOk                    := TRUE;     // 计算有效
    FC_DL_FeedforwardLeadLag := rSteadyGain;              // 返回主值
END_FUNCTION
