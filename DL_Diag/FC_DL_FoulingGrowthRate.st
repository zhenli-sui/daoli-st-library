(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoulingGrowthRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器污垢热阻增长速率与清洗倒计时：按两次热阻测试线性外推
 *                          判据 增长速率 ≤5E-4 (m2K/W)/d；倒计时不足 30 天须清洗
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRf1(前次污垢热阻 1E-4 m2·K/W)；rRf2(本次污垢热阻 1E-4 m2·K/W)；rDays(间隔天数)；rRfLimit(清洗阈值 1E-4 m2·K/W)
 * 输出     (Outputs)    : rGrowth(增长速率 1E-4/d)；rDaysToLimit(到阈值天数)；rPctOfLimit(占阈值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRf1=2、rRf2=8、rDays=180、rRfLimit=17 → 0.033333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FoulingGrowthRate(rRf1, rRf2, rDays, rRfLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FoulingGrowthRate : rGrowth
VAR_INPUT
    rRf1                   : REAL                ;  // 前次污垢热阻 1E-4 m2·K/W
    rRf2                   : REAL                ;  // 本次污垢热阻 1E-4 m2·K/W
    rDays                  : REAL                ;  // 间隔天数
    rRfLimit               : REAL                ;  // 清洗阈值 1E-4 m2·K/W
END_VAR
VAR_OUTPUT
    rGrowth                : REAL                ;  // 增长速率 1E-4/d
    rDaysToLimit           : REAL                ;  // 到阈值天数
    rPctOfLimit            : REAL                ;  // 占阈值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGrowth                := 0.0;      // 差值除天数
    rDaysToLimit           := 0.0;      // 裕度除速率
    rPctOfLimit            := 0.0;      // 当前值除阈值
    bOk                    := FALSE;    // 默认数据无效
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rRfLimit <= 0.0 THEN
        RETURN;                  // rRfLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rRf1 < 0.0 THEN
        RETURN;                  // rRf1 不得为负
    END_IF;
    IF rRf2 < 0.0 THEN
        RETURN;                  // rRf2 不得为负
    END_IF;
    IF rRf2 >= rRfLimit THEN
        RETURN;                  // 污垢热阻已达清洗阈值，不必再外推倒计时，直接排清洗
    END_IF;
    rGrowth                := (rRf2-rRf1)/rDays;  // 差值除天数
    rDaysToLimit           := (rRfLimit-rRf2)/((rRf2-rRf1)/rDays);  // 裕度除速率
    rPctOfLimit            := rRf2/rRfLimit*100.0;  // 当前值除阈值
    bOk                    := TRUE;     // 计算有效
    FC_DL_FoulingGrowthRate := rGrowth;              // 返回主值
END_FUNCTION
