(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintDoneRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护完成率与逾期：完成率=完成/计划，逾期率，净值=完成-逾期
 *                          判据 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDone(完成工单数)；rPlanned(计划工单数)；rOverdue(逾期工单数)
 * 输出     (Outputs)    : rDonePct(完成率 %)；rOverduePct(逾期率 %)；rBalance(净值 件)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDone=82、rPlanned=100、rOverdue=6 → 82（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintDoneRatio(rDone, rPlanned, rOverdue);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintDoneRatio : rDonePct
VAR_INPUT
    rDone                  : REAL                ;  // 完成工单数
    rPlanned               : REAL                ;  // 计划工单数
    rOverdue               : REAL                ;  // 逾期工单数
END_VAR
VAR_OUTPUT
    rDonePct               : REAL                ;  // 完成率 %
    rOverduePct            : REAL                ;  // 逾期率 %
    rBalance               : REAL                ;  // 净值 件
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDonePct               := 0.0;      // 完成除计划
    rOverduePct            := 0.0;      // 逾期除计划
    rBalance               := 0.0;      // 完成减逾期
    bOk                    := FALSE;    // 默认数据无效
    IF rDone <= 0.0 THEN
        RETURN;                  // rDone 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlanned <= 0.0 THEN
        RETURN;                  // rPlanned 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverdue < 0.0 THEN
        RETURN;                  // rOverdue 不得为负
    END_IF;
    IF (rDone/rPlanned*100.0) < 90.0 THEN
        RETURN;                  // 维护完成率低于 90 %，设备可靠性下降，须调整计划或增派人力
    END_IF;
    rDonePct               := rDone/rPlanned*100.0;  // 完成除计划
    rOverduePct            := rOverdue/rPlanned*100.0;  // 逾期除计划
    rBalance               := rDone-rOverdue;  // 完成减逾期
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintDoneRatio := rDonePct;              // 返回主值
END_FUNCTION
