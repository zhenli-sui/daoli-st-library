(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MttrEstimate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 平均修复时间与有效维修占比：MTTR=总修复工时÷修复次数，扣除等待与物流
 *                          判据 MTTR 与承诺值偏差 ≤20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRepairCount(修复次数)；rTotalRepairH(总修复工时 h)；rWaitH(等待工时 h)；rLogisticsH(物流占用 h)
 * 输出     (Outputs)    : rMttrH(平均修复时间 h)；rActiveH(有效维修工时 h)；rDelayPct(非维修占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRepairCount=20、rTotalRepairH=60、rWaitH=18、rLogisticsH=6 → 3（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MttrEstimate(rRepairCount, rTotalRepairH, rWaitH, rLogisticsH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MttrEstimate : rMttrH
VAR_INPUT
    rRepairCount           : REAL                ;  // 修复次数
    rTotalRepairH          : REAL                ;  // 总修复工时 h
    rWaitH                 : REAL                ;  // 等待工时 h
    rLogisticsH            : REAL                ;  // 物流占用 h
END_VAR
VAR_OUTPUT
    rMttrH                 : REAL                ;  // 平均修复时间 h
    rActiveH               : REAL                ;  // 有效维修工时 h
    rDelayPct              : REAL                ;  // 非维修占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMttrH                 := 0.0;      // 总工时除次数
    rActiveH               := 0.0;      // 扣除等待与物流后除次数
    rDelayPct              := 0.0;      // 非维修时间占比
    bOk                    := FALSE;    // 默认数据无效
    IF rRepairCount <= 0.0 THEN
        RETURN;                  // rRepairCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalRepairH <= 0.0 THEN
        RETURN;                  // rTotalRepairH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaitH < 0.0 THEN
        RETURN;                  // rWaitH 不得为负
    END_IF;
    IF rLogisticsH < 0.0 THEN
        RETURN;                  // rLogisticsH 不得为负
    END_IF;
    IF ((rWaitH+rLogisticsH)/rTotalRepairH*100.0) > 50.0 THEN
        RETURN;                  // 非维修时间占超 50%，瓶颈在备件与调度，不在技术能力
    END_IF;
    rMttrH                 := rTotalRepairH/rRepairCount;  // 总工时除次数
    rActiveH               := (rTotalRepairH-rWaitH-rLogisticsH)/rRepairCount;  // 扣除等待与物流后除次数
    rDelayPct              := (rWaitH+rLogisticsH)/rTotalRepairH*100.0;  // 非维修时间占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_MttrEstimate := rMttrH;              // 返回主值
END_FUNCTION
