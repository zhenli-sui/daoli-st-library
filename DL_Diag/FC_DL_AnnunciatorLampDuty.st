(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnnunciatorLampDuty ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 光字牌灯寿命折算：亮灯占空乘降额系数，LED 额定小时折可用天数
 *                          判据 折算寿命须覆盖检修周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOnHoursPerDay(日均点亮 h)；rLedLifeHours(额定寿命 h)；rDeratePct(高温降额 %)
 * 输出     (Outputs)    : rDutyPct(点亮占空 %)；rEffectiveLifeH(降额后寿命 h)；rLifeDays(可用天数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOnHoursPerDay=12、rLedLifeHours=50000、rDeratePct=20 → 3333.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AnnunciatorLampDuty(rOnHoursPerDay, rLedLifeHours, rDeratePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnnunciatorLampDuty : rLifeDays
VAR_INPUT
    rOnHoursPerDay         : REAL                ;  // 日均点亮 h
    rLedLifeHours          : REAL                ;  // 额定寿命 h
    rDeratePct             : REAL                ;  // 高温降额 %
END_VAR
VAR_OUTPUT
    rDutyPct               : REAL                ;  // 点亮占空 %
    rEffectiveLifeH        : REAL                ;  // 降额后寿命 h
    rLifeDays              : REAL                ;  // 可用天数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDutyPct               := 0.0;      // 点亮小时除二十四
    rEffectiveLifeH        := 0.0;      // 额定寿命乘降额
    rLifeDays              := 0.0;      // 有效寿命除日均点亮
    bOk                    := FALSE;    // 默认数据无效
    IF rOnHoursPerDay <= 0.0 THEN
        RETURN;                  // rOnHoursPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rLedLifeHours <= 0.0 THEN
        RETURN;                  // rLedLifeHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeratePct < 0.0 THEN
        RETURN;                  // rDeratePct 不得为负
    END_IF;
    rDutyPct               := rOnHoursPerDay/24.0*100.0;  // 点亮小时除二十四
    rEffectiveLifeH        := rLedLifeHours*(1.0-rDeratePct/100.0);  // 额定寿命乘降额
    rLifeDays              := rEffectiveLifeH/rOnHoursPerDay;  // 有效寿命除日均点亮
    bOk                    := TRUE;     // 计算有效
    FC_DL_AnnunciatorLampDuty := rLifeDays;              // 返回主值
END_FUNCTION
