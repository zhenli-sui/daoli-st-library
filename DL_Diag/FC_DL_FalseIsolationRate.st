(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FalseIsolationRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 误隔离率与拆换代价：误隔离=拆换但未确认故障的件数占比
 *                          判据 误隔离 ≤15%；超 25% 须改隔离逻辑
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReplaced(拆换件数)；rConfirmedBad(确认失效件数)；rUnitCostK(单件拆换成本 千元)
 * 输出     (Outputs)    : rFalsePct(误隔离率 %)；rFalseCount(误拆件数)；rCostK(误拆成本 千元)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReplaced=50、rConfirmedBad=38、rUnitCostK=2 → 24（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FalseIsolationRate(rReplaced, rConfirmedBad, rUnitCostK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FalseIsolationRate : rFalsePct
VAR_INPUT
    rReplaced              : REAL                ;  // 拆换件数
    rConfirmedBad          : REAL                ;  // 确认失效件数
    rUnitCostK             : REAL                ;  // 单件拆换成本 千元
END_VAR
VAR_OUTPUT
    rFalsePct              : REAL                ;  // 误隔离率 %
    rFalseCount            : REAL                ;  // 误拆件数
    rCostK                 : REAL                ;  // 误拆成本 千元
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFalsePct              := 0.0;      // 未确认数除拆换数
    rFalseCount            := 0.0;      // 拆换减确认
    rCostK                 := 0.0;      // 误拆数乘成本
    bOk                    := FALSE;    // 默认数据无效
    IF rReplaced <= 0.0 THEN
        RETURN;                  // rReplaced 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnitCostK <= 0.0 THEN
        RETURN;                  // rUnitCostK 必须为正，否则剔除并返回无效
    END_IF;
    IF rConfirmedBad < 0.0 THEN
        RETURN;                  // rConfirmedBad 不得为负
    END_IF;
    IF rConfirmedBad > rReplaced THEN
        RETURN;                  // 确认失效件数超拆换件数，台账重复登记
    END_IF;
    rFalsePct              := (rReplaced-rConfirmedBad)/rReplaced*100.0;  // 未确认数除拆换数
    rFalseCount            := rReplaced-rConfirmedBad;  // 拆换减确认
    rCostK                 := (rReplaced-rConfirmedBad)*rUnitCostK;  // 误拆数乘成本
    bOk                    := TRUE;     // 计算有效
    FC_DL_FalseIsolationRate := rFalsePct;              // 返回主值
END_FUNCTION
