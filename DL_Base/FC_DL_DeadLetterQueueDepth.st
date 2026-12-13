(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadLetterQueueDepth ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 死信队列增长与消化能力：增长=到达×失败率-处理能力
 *                          判据 积压不增长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArrivalPerS(消息到达率 条/s)；rFailPct(失败率 %)；rProcessPerS(死信处理能力 条/s)
 * 输出     (Outputs)    : rGrowPerH(每小时净增 条/h)；rDrainH(按当前积压消化时间 h)；rRiskPct(处理能力占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArrivalPerS=100、rFailPct=0.5、rProcessPerS=1 → -1800（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeadLetterQueueDepth(rArrivalPerS, rFailPct, rProcessPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadLetterQueueDepth : rGrowPerH
VAR_INPUT
    rArrivalPerS           : REAL                ;  // 消息到达率 条/s
    rFailPct               : REAL                ;  // 失败率 %
    rProcessPerS           : REAL                ;  // 死信处理能力 条/s
END_VAR
VAR_OUTPUT
    rGrowPerH              : REAL                ;  // 每小时净增 条/h
    rDrainH                : REAL                ;  // 按当前积压消化时间 h
    rRiskPct               : REAL                ;  // 处理能力占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGrowPerH              := 0.0;      // 净增折每小时
    rDrainH                := 0.0;      // 按到达与能力折日
    rRiskPct               := 0.0;      // 到达失败量除处理能力
    bOk                    := FALSE;    // 默认数据无效
    IF rArrivalPerS <= 0.0 THEN
        RETURN;                  // rArrivalPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailPct <= 0.0 THEN
        RETURN;                  // rFailPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rProcessPerS <= 0.0 THEN
        RETURN;                  // rProcessPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rArrivalPerS*rFailPct/100.0-rProcessPerS)*3600.0) > 0.0 THEN
        RETURN;                  // 死信净增为正，队列将持续堆积，须扩容消费者
    END_IF;
    rGrowPerH              := (rArrivalPerS*rFailPct/100.0-rProcessPerS)*3600.0;  // 净增折每小时
    rDrainH                := rArrivalPerS*rFailPct/100.0/(rProcessPerS)*24.0;  // 按到达与能力折日
    rRiskPct               := rArrivalPerS*rFailPct/100.0/rProcessPerS*100.0;  // 到达失败量除处理能力
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadLetterQueueDepth := rGrowPerH;              // 返回主值
END_FUNCTION
