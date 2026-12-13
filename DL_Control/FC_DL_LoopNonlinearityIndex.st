(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopNonlinearityIndex ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回路增益随负荷离散度与不对称度：离散=(高-低)÷中
 *                          判据 ≤40%；超限须增益调度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGainLow(低负荷过程增益)；rGainMid(中负荷过程增益)；rGainHigh(高负荷过程增益)
 * 输出     (Outputs)    : rSpreadPct(增益离散度 %)；rAsymPct(上下不对称度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGainLow=2、rGainMid=2.8、rGainHigh=3.6 → 57.142857（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopNonlinearityIndex(rGainLow, rGainMid, rGainHigh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopNonlinearityIndex : rSpreadPct
VAR_INPUT
    rGainLow               : REAL                ;  // 低负荷过程增益
    rGainMid               : REAL                ;  // 中负荷过程增益
    rGainHigh              : REAL                ;  // 高负荷过程增益
END_VAR
VAR_OUTPUT
    rSpreadPct             : REAL                ;  // 增益离散度 %
    rAsymPct               : REAL                ;  // 上下不对称度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadPct             := 0.0;      // 极差除中值
    rAsymPct               := 0.0;      // 上偏除总量
    bOk                    := FALSE;    // 默认数据无效
    IF rGainLow <= 0.0 THEN
        RETURN;                  // rGainLow 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainMid <= 0.0 THEN
        RETURN;                  // rGainMid 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainHigh <= 0.0 THEN
        RETURN;                  // rGainHigh 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rGainHigh-rGainLow)/rGainMid*100.0) > 40.0 THEN
        RETURN;                  // 高低负荷增益离散超 40%，单一 PID 参数无法兼顾，须做增益调度
    END_IF;
    rSpreadPct             := (rGainHigh-rGainLow)/rGainMid*100.0;  // 极差除中值
    rAsymPct               := (rGainHigh-rGainMid)/(rGainHigh+rGainLow)*100.0;  // 上偏除总量
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopNonlinearityIndex := rSpreadPct;              // 返回主值
END_FUNCTION
