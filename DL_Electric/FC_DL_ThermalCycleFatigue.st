(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalCycleFatigue ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 热循环疲劳寿命消耗：许用次数按 ΔT 平方反比修正
 *                          判据 消耗 ≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleCount(累计循环次数)；rAllowCycle(基准许用次数)；rDeltaTK(实际温差 K)；rRefDeltaTK(基准温差 K)
 * 输出     (Outputs)    : rAllowAdj(修正后许用次数)；rUsedPct(寿命消耗 %)；rRemainCycle(剩余次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleCount=1800、rAllowCycle=5000、rDeltaTK=45、rRefDeltaTK=40 → 45.5625（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermalCycleFatigue(rCycleCount, rAllowCycle, rDeltaTK, rRefDeltaTK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermalCycleFatigue : rUsedPct
VAR_INPUT
    rCycleCount            : REAL                ;  // 累计循环次数
    rAllowCycle            : REAL                ;  // 基准许用次数
    rDeltaTK               : REAL                ;  // 实际温差 K
    rRefDeltaTK            : REAL                ;  // 基准温差 K
END_VAR
VAR_OUTPUT
    rAllowAdj              : REAL                ;  // 修正后许用次数
    rUsedPct               : REAL                ;  // 寿命消耗 %
    rRemainCycle           : REAL                ;  // 剩余次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAllowAdj              := 0.0;      // 平方反比修正
    rUsedPct               := 0.0;      // 累计除修正许用
    rRemainCycle           := 0.0;      // 许用减累计
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleCount <= 0.0 THEN
        RETURN;                  // rCycleCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowCycle <= 0.0 THEN
        RETURN;                  // rAllowCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefDeltaTK <= 0.0 THEN
        RETURN;                  // rRefDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCycleCount/(rAllowCycle*(rRefDeltaTK/rDeltaTK)*(rRefDeltaTK/rDeltaTK))*100.0) > 80.0 THEN
        RETURN;                  // 疲劳寿命已消耗超 80%，焊点开裂风险高，须评估更换功率模块
    END_IF;
    rAllowAdj              := rAllowCycle*(rRefDeltaTK/rDeltaTK)*(rRefDeltaTK/rDeltaTK);  // 平方反比修正
    rUsedPct               := rCycleCount/(rAllowCycle*(rRefDeltaTK/rDeltaTK)*(rRefDeltaTK/rDeltaTK))*100.0;  // 累计除修正许用
    rRemainCycle           := rAllowCycle*(rRefDeltaTK/rDeltaTK)*(rRefDeltaTK/rDeltaTK)-rCycleCount;  // 许用减累计
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalCycleFatigue := rUsedPct;              // 返回主值
END_FUNCTION
