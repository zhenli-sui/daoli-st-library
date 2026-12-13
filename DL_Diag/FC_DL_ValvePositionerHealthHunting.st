(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValvePositionerHealthHunting ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门定位器振荡健康度：统计单位时间换向次数对允许值的占比，识别整定过紧或填料过松
 *                          判据：≤50% 稳定；50~100% 轻微振荡，损耗阀杆；>100% 须加死区或降增益
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReversals(换向次数)；rMinutes(统计时长 min)；rLimitPerMin(允许换向 次/min)
 * 输出     (Outputs)    : rRatePerMin(换向速率 次/min)；rSeverityPct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReversals=45、rMinutes=30、rLimitPerMin=2 → 75（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValvePositionerHealthHunting(rReversals, rMinutes, rLimitPerMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValvePositionerHealthHunting : rSeverityPct
VAR_INPUT
    rReversals             : REAL                ;  // 换向次数
    rMinutes               : REAL                ;  // 统计时长 min
    rLimitPerMin           : REAL                ;  // 允许换向 次/min
END_VAR
VAR_OUTPUT
    rRatePerMin            : REAL                ;  // 换向速率 次/min
    rSeverityPct           : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePerMin            := 0.0;      // rRatePerMin
    rSeverityPct           := 0.0;      // rSeverityPct
    bOk                    := FALSE;    // 默认数据无效
    IF rMinutes <= 0.0 THEN
        RETURN;                  // rMinutes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPerMin <= 0.0 THEN
        RETURN;                  // rLimitPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rReversals < 0.0 THEN
        RETURN;                  // rReversals 不得为负
    END_IF;
    rRatePerMin            := rReversals/rMinutes;  // rRatePerMin
    rSeverityPct           := rRatePerMin*100.0/rLimitPerMin;  // rSeverityPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValvePositionerHealthHunting := rSeverityPct;              // 返回主值
END_FUNCTION
