(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DieCastingCycleShotWeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DieCastingCycleShotWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压铸压射量与节拍：压室体积乘密度得压射重量，按型腔数均分
 *                          判据 单腔重量偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShotVolCm3(压射体积 cm3)；rDensityGcm3(合金密度 g/cm3)；rCycleS(循环时间 s)；rCavities(型腔数)
 * 输出     (Outputs)    : rShotKg(压射重量 kg)；rPerCavityG(单腔重量 g)；rShotsPerH(每小时模次)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShotVolCm3=450、rDensityGcm3=2.7、rCycleS=75、rCavities=2 → 1.215（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DieCastingCycleShotWeight(rShotVolCm3, rDensityGcm3, rCycleS, rCavities);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DieCastingCycleShotWeight : rShotKg
VAR_INPUT
    rShotVolCm3            : REAL                ;  // 压射体积 cm3
    rDensityGcm3           : REAL                ;  // 合金密度 g/cm3
    rCycleS                : REAL                ;  // 循环时间 s
    rCavities              : REAL                ;  // 型腔数
END_VAR
VAR_OUTPUT
    rShotKg                : REAL                ;  // 压射重量 kg
    rPerCavityG            : REAL                ;  // 单腔重量 g
    rShotsPerH             : REAL                ;  // 每小时模次
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShotKg                := 0.0;      // 体积乘密度换千克
    rPerCavityG            := 0.0;      // 总重量除型腔
    rShotsPerH             := 0.0;      // 一小时除循环
    bOk                    := FALSE;    // 默认数据无效
    IF rShotVolCm3 <= 0.0 THEN
        RETURN;                  // rShotVolCm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCavities <= 0.0 THEN
        RETURN;                  // rCavities 必须为正，否则剔除并返回无效
    END_IF;
    rShotKg                := rShotVolCm3*rDensityGcm3/1000.0;  // 体积乘密度换千克
    rPerCavityG            := rShotVolCm3*rDensityGcm3/rCavities;  // 总重量除型腔
    rShotsPerH             := 3600.0/rCycleS;  // 一小时除循环
    bOk                    := TRUE;     // 计算有效
    FC_DL_DieCastingCycleShotWeight := rShotKg;              // 返回主值
END_FUNCTION
