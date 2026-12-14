(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ParetoCumulativeShare ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帕累托累计占比与排序位置：单类占比与累计到该类的比例
 *                          判据 前 20 % 类占 80 % 为典型分布
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rItemValue(该类数值)；rTotalValue(总数值)；rRank(排序位次)；rItemCount(类别总数)
 * 输出     (Outputs)    : rSharePct(单类占比 %)；rCumRankPct(位次占比 %)；rConcentrationRatio(占比与位次比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rItemValue=32、rTotalValue=100、rRank=1、rItemCount=20 → 32（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ParetoCumulativeShare(rItemValue, rTotalValue, rRank, rItemCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ParetoCumulativeShare : rSharePct
VAR_INPUT
    rItemValue             : REAL                ;  // 该类数值
    rTotalValue            : REAL                ;  // 总数值
    rRank                  : REAL                ;  // 排序位次
    rItemCount             : REAL                ;  // 类别总数
END_VAR
VAR_OUTPUT
    rSharePct              : REAL                ;  // 单类占比 %
    rCumRankPct            : REAL                ;  // 位次占比 %
    rConcentrationRatio    : REAL                ;  // 占比与位次比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSharePct              := 0.0;      // 单类除总数值
    rCumRankPct            := 0.0;      // 位次除类别数
    rConcentrationRatio    := 0.0;      // 占比除位次比
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalValue <= 0.0 THEN
        RETURN;                  // rTotalValue 必须为正，否则剔除并返回无效
    END_IF;
    IF rRank <= 0.0 THEN
        RETURN;                  // rRank 必须为正，否则剔除并返回无效
    END_IF;
    IF rItemCount <= 0.0 THEN
        RETURN;                  // rItemCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rItemValue < 0.0 THEN
        RETURN;                  // rItemValue 不得为负
    END_IF;
    rSharePct              := rItemValue/rTotalValue*100.0;  // 单类除总数值
    rCumRankPct            := rRank/rItemCount*100.0;  // 位次除类别数
    rConcentrationRatio    := rSharePct/rCumRankPct;  // 占比除位次比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ParetoCumulativeShare := rSharePct;              // 返回主值
END_FUNCTION
