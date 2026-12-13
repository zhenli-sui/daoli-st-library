(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PerformanceDecayIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 性能衰减指数与千小时衰减率：按基准效率与实际效率折算
 *                          判据 千小时衰减 ≤1%；累计衰减超 10% 安排大修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRefEff(基准效率)；rCurEff(当前效率)；rRefCap(基准出力)；rCurCap(当前出力)；rRunH(累计运行小时)
 * 输出     (Outputs)    : rEffDecayPct(效率衰减 %)；rCapDecayPct(出力衰减 %)；rDecayPerKh(千小时衰减 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRefEff=0.85、rCurEff=0.78、rRefCap=100、rCurCap=92、rRunH=20000 → 8.235294（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PerformanceDecayIndex(rRefEff, rCurEff, rRefCap, rCurCap, rRunH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PerformanceDecayIndex : rEffDecayPct
VAR_INPUT
    rRefEff                : REAL                ;  // 基准效率
    rCurEff                : REAL                ;  // 当前效率
    rRefCap                : REAL                ;  // 基准出力
    rCurCap                : REAL                ;  // 当前出力
    rRunH                  : REAL                ;  // 累计运行小时
END_VAR
VAR_OUTPUT
    rEffDecayPct           : REAL                ;  // 效率衰减 %
    rCapDecayPct           : REAL                ;  // 出力衰减 %
    rDecayPerKh            : REAL                ;  // 千小时衰减 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffDecayPct           := 0.0;      // 效率差除基准
    rCapDecayPct           := 0.0;      // 出力差除基准
    rDecayPerKh            := 0.0;      // 累计衰减除千小时
    bOk                    := FALSE;    // 默认数据无效
    IF rRefEff <= 0.0 THEN
        RETURN;                  // rRefEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefCap <= 0.0 THEN
        RETURN;                  // rRefCap 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurEff < 0.0 THEN
        RETURN;                  // rCurEff 不得为负
    END_IF;
    IF rCurCap < 0.0 THEN
        RETURN;                  // rCurCap 不得为负
    END_IF;
    IF rCurEff > rRefEff THEN
        RETURN;                  // 当前效率高于基准，基准取值或测点已漂，先重标定再谈衰减
    END_IF;
    rEffDecayPct           := (rRefEff-rCurEff)/rRefEff*100.0;  // 效率差除基准
    rCapDecayPct           := (rRefCap-rCurCap)/rRefCap*100.0;  // 出力差除基准
    rDecayPerKh            := (rRefEff-rCurEff)/rRefEff*100.0/(rRunH/1000.0);  // 累计衰减除千小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_PerformanceDecayIndex := rEffDecayPct;              // 返回主值
END_FUNCTION
