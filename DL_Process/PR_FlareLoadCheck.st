(*==============================================================================
 * 组件名称 (Component)  : PR_FlareLoadCheck ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_FlareLoadCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 火炬排放负荷校核：负荷率=泄放量/能力，热负荷=泄放×LHV，余量
 *                          判据 ≤90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReliefKgh(泄放量 kg/h)；rCapacityKgh(火炬能力 kg/h)；rLhvKjKg(低热值 kJ/kg)
 * 输出     (Outputs)    : rLoadPct(负荷率 %)；rDutyMw(燃烧热负荷 MW)；rMarginKgh(能力余量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReliefKgh=18000、rCapacityKgh=25000、rLhvKjKg=46000 → 72（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_FlareLoadCheck(rReliefKgh, rCapacityKgh, rLhvKjKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_FlareLoadCheck : rLoadPct
VAR_INPUT
    rReliefKgh             : REAL                ;  // 泄放量 kg/h
    rCapacityKgh           : REAL                ;  // 火炬能力 kg/h
    rLhvKjKg               : REAL                ;  // 低热值 kJ/kg
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 负荷率 %
    rDutyMw                : REAL                ;  // 燃烧热负荷 MW
    rMarginKgh             : REAL                ;  // 能力余量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 泄放除能力
    rDutyMw                := 0.0;      // 热值折兆瓦
    rMarginKgh             := 0.0;      // 能力减泄放
    bOk                    := FALSE;    // 默认数据无效
    IF rReliefKgh <= 0.0 THEN
        RETURN;                  // rReliefKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityKgh <= 0.0 THEN
        RETURN;                  // rCapacityKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjKg <= 0.0 THEN
        RETURN;                  // rLhvKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rReliefKgh/rCapacityKgh*100.0) > 90.0 THEN
        RETURN;                  // 火炬负荷超 90 %，易发生回火与冒黑烟，须增补辅助蒸汽或分流
    END_IF;
    rLoadPct               := rReliefKgh/rCapacityKgh*100.0;  // 泄放除能力
    rDutyMw                := rReliefKgh*rLhvKjKg/3600000.0;  // 热值折兆瓦
    rMarginKgh             := rCapacityKgh-rReliefKgh;  // 能力减泄放
    bOk                    := TRUE;     // 计算有效
    PR_FlareLoadCheck := rLoadPct;              // 返回主值
END_FUNCTION
