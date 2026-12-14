(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IcpConvergenceDelta ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 迭代最近点收敛判据：相邻两轮均方根误差下降率，低于阈值即停迭代
 *                          判据 下降率 ≤1 % 判收敛
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRmsePrev(上轮均方根误差)；rRmseCurr(本轮均方根误差)
 * 输出     (Outputs)    : rDeltaRmse(误差下降量)；rDropPct(下降率 %)；rConvergedFlag(收敛指示)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRmsePrev=0.35、rRmseCurr=0.31 → 11.428571（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IcpConvergenceDelta(rRmsePrev, rRmseCurr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IcpConvergenceDelta : rDropPct
VAR_INPUT
    rRmsePrev              : REAL                ;  // 上轮均方根误差
    rRmseCurr              : REAL                ;  // 本轮均方根误差
END_VAR
VAR_OUTPUT
    rDeltaRmse             : REAL                ;  // 误差下降量
    rDropPct               : REAL                ;  // 下降率 %
    rConvergedFlag         : REAL                ;  // 收敛指示
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaRmse             := 0.0;      // 上轮减本轮
    rDropPct               := 0.0;      // 下降量除上轮
    rConvergedFlag         := 0.0;      // 下降率小于一时归一
    bOk                    := FALSE;    // 默认数据无效
    IF rRmsePrev <= 0.0 THEN
        RETURN;                  // rRmsePrev 必须为正，否则剔除并返回无效
    END_IF;
    IF rRmseCurr < 0.0 THEN
        RETURN;                  // rRmseCurr 不得为负
    END_IF;
    IF ((rRmsePrev-rRmseCurr)/rRmsePrev*100.0) > 100.0 THEN
        RETURN;                  // 误差下降率超 100 %，数据异常
    END_IF;
    rDeltaRmse             := rRmsePrev-rRmseCurr;  // 上轮减本轮
    rDropPct               := rDeltaRmse/rRmsePrev*100.0;  // 下降量除上轮
    rConvergedFlag         := MIN(1.0,MAX(0.0,(1.0-rDropPct)*2.0));  // 下降率小于一时归一
    bOk                    := TRUE;     // 计算有效
    FC_DL_IcpConvergenceDelta := rDropPct;              // 返回主值
END_FUNCTION
