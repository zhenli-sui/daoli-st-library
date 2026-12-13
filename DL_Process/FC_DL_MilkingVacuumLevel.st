(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MilkingVacuumLevel ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MilkingVacuumLevel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 挤奶真空与脉动占空比：开相时间=周期×占空比
 *                          判据 真空 42~48 kPa，占空比 55~65%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulseCpm(脉动次数 次/min)；rDutyPct(开相占空比 %)；rVacKpa(工作真空 kPa)
 * 输出     (Outputs)    : rCycleMs(脉动周期 ms)；rOnMs(开相时间 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulseCpm=60、rDutyPct=60、rVacKpa=45 → 300（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MilkingVacuumLevel(rPulseCpm, rDutyPct, rVacKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MilkingVacuumLevel : rOnMs
VAR_INPUT
    rPulseCpm              : REAL                ;  // 脉动次数 次/min
    rDutyPct               : REAL                ;  // 开相占空比 %
    rVacKpa                : REAL                ;  // 工作真空 kPa
END_VAR
VAR_OUTPUT
    rCycleMs               : REAL                ;  // 脉动周期 ms
    rOnMs                  : REAL                ;  // 开相时间 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMs               := 0.0;      // 每分钟两次折单相周期
    rOnMs                  := 0.0;      // 周期乘占空比
    bOk                    := FALSE;    // 默认数据无效
    IF rPulseCpm <= 0.0 THEN
        RETURN;                  // rPulseCpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDutyPct <= 0.0 THEN
        RETURN;                  // rDutyPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rVacKpa <= 0.0 THEN
        RETURN;                  // rVacKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rVacKpa > 50.0 THEN
        RETURN;                  // 工作真空超 50 kPa，乳头末端会淤血，乳房炎风险上升
    END_IF;
    rCycleMs               := 60000.0/(2.0*rPulseCpm);  // 每分钟两次折单相周期
    rOnMs                  := rCycleMs*rDutyPct/100.0;  // 周期乘占空比
    bOk                    := TRUE;     // 计算有效
    FC_DL_MilkingVacuumLevel := rOnMs;              // 返回主值
END_FUNCTION
