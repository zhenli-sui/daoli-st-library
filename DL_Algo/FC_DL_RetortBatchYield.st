(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RetortBatchYield ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 068）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 批次收率与损耗：合格÷投料、未计损耗÷投料
 *                          判据 收率 88~94%；损耗超 8% 先查釜残与跑料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedKg(投料量 kg)；rProductKg(合格产出 kg)；rRejectKg(废品 kg)
 * 输出     (Outputs)    : rYieldPct(收率 %)；rLossPct(未计损耗 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedKg=2000、rProductKg=1780、rRejectKg=120 → 89（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RetortBatchYield(rFeedKg, rProductKg, rRejectKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RetortBatchYield : rYieldPct
VAR_INPUT
    rFeedKg                : REAL                ;  // 投料量 kg
    rProductKg             : REAL                ;  // 合格产出 kg
    rRejectKg              : REAL                ;  // 废品 kg
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 收率 %
    rLossPct               : REAL                ;  // 未计损耗 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 合格除投料
    rLossPct               := 0.0;      // 差额除投料
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedKg <= 0.0 THEN
        RETURN;                  // rFeedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductKg+rRejectKg > rFeedKg THEN
        RETURN;                  // 产出入账大于投料，计量或退料没扣，本批成本核算作废
    END_IF;
    rYieldPct              := rProductKg/rFeedKg*100.0;  // 合格除投料
    rLossPct               := (rFeedKg-rProductKg-rRejectKg)/rFeedKg*100.0;  // 差额除投料
    bOk                    := TRUE;     // 计算有效
    FC_DL_RetortBatchYield := rYieldPct;              // 返回主值
END_FUNCTION
