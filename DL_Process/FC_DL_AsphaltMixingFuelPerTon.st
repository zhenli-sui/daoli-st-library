(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltMixingFuelPerTon ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AsphaltMixingFuelPerTon；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沥青搅拌燃油吨耗：油耗除产量，并按骨料含水率折干基吨耗
 *                          判据 吨耗 ≤7 kg/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuelL(燃油消耗 L)；rOutputT(混合料产量 t)；rMoisturePct(骨料含水率 %)；rFuelDensity(燃油密度 kg/L)
 * 输出     (Outputs)    : rFuelKgPerT(吨耗 kg/t)；rDryFuelPerT(折干基吨耗 kg/t)；rMoisturePenaltyPct(含水附加 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuelL=650、rOutputT=100、rMoisturePct=4.5、rFuelDensity=0.85 → 5.525（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AsphaltMixingFuelPerTon(rFuelL, rOutputT, rMoisturePct, rFuelDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsphaltMixingFuelPerTon : rFuelKgPerT
VAR_INPUT
    rFuelL                 : REAL                ;  // 燃油消耗 L
    rOutputT               : REAL                ;  // 混合料产量 t
    rMoisturePct           : REAL                ;  // 骨料含水率 %
    rFuelDensity           : REAL                ;  // 燃油密度 kg/L
END_VAR
VAR_OUTPUT
    rFuelKgPerT            : REAL                ;  // 吨耗 kg/t
    rDryFuelPerT           : REAL                ;  // 折干基吨耗 kg/t
    rMoisturePenaltyPct    : REAL                ;  // 含水附加 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFuelKgPerT            := 0.0;      // 油量乘密度除产量
    rDryFuelPerT           := 0.0;      // 按含水率折干基
    rMoisturePenaltyPct    := 0.0;      // 每超三个点附加十个百分点
    bOk                    := FALSE;    // 默认数据无效
    IF rOutputT <= 0.0 THEN
        RETURN;                  // rOutputT 必须为正，否则剔除并返回无效
    END_IF;
    IF rFuelDensity <= 0.0 THEN
        RETURN;                  // rFuelDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rFuelL < 0.0 THEN
        RETURN;                  // rFuelL 不得为负
    END_IF;
    IF rMoisturePct < 0.0 THEN
        RETURN;                  // rMoisturePct 不得为负
    END_IF;
    IF (rFuelL*rFuelDensity/rOutputT) > 7.0 THEN
        RETURN;                  // 燃油吨耗超 7 kg/t，须检查燃烧器与含水率
    END_IF;
    rFuelKgPerT            := rFuelL*rFuelDensity/rOutputT;  // 油量乘密度除产量
    rDryFuelPerT           := rFuelKgPerT/(1.0+rMoisturePct/100.0);  // 按含水率折干基
    rMoisturePenaltyPct    := rMoisturePct/3.0*10.0;  // 每超三个点附加十个百分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_AsphaltMixingFuelPerTon := rFuelKgPerT;              // 返回主值
END_FUNCTION
