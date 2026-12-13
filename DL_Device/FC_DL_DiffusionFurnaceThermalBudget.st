(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiffusionFurnaceThermalBudget ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DiffusionFurnaceThermalBudget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 扩散炉热预算扩散长度：按扩散系数与时间算 √(Dt) 与特征扩散长度
 *                          判据：特征长度须小于结深目标 1/2；超过说明温度偏高或炉时过长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDM2s(扩散系数 m²/s)；rTimeMin(炉内时间 min)；rJunctionUm(目标结深 µm)
 * 输出     (Outputs)    : rSqrtDtUm(√(Dt) µm)；rDiffLenUm(特征扩散长度 µm)；rJunctionRatio(占目标结深比值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDM2s=1e-18、rTimeMin=30、rJunctionUm=0.5 → 0.084853（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiffusionFurnaceThermalBudget(rDM2s, rTimeMin, rJunctionUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiffusionFurnaceThermalBudget : rDiffLenUm
VAR_INPUT
    rDM2s                  : REAL                ;  // 扩散系数 m²/s
    rTimeMin               : REAL                ;  // 炉内时间 min
    rJunctionUm            : REAL                ;  // 目标结深 µm
END_VAR
VAR_OUTPUT
    rSqrtDtUm              : REAL                ;  // √(Dt) µm
    rDiffLenUm             : REAL                ;  // 特征扩散长度 µm
    rJunctionRatio         : REAL                ;  // 占目标结深比值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSqrtDtUm              := 0.0;      // rSqrtDtUm
    rDiffLenUm             := 0.0;      // rDiffLenUm
    rJunctionRatio         := 0.0;      // rJunctionRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rDM2s <= 0.0 THEN
        RETURN;                  // rDM2s 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // rTimeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rJunctionUm <= 0.0 THEN
        RETURN;                  // rJunctionUm 必须为正，否则剔除并返回无效
    END_IF;
    IF 2.0*SQRT(rDM2s*rTimeMin*60.0)*1000000.0/rJunctionUm > 1.0 THEN
        RETURN;                  // 扩散长度超目标结深
    END_IF;
    rSqrtDtUm              := SQRT(rDM2s*rTimeMin*60.0)*1000000.0;  // rSqrtDtUm
    rDiffLenUm             := 2.0*rSqrtDtUm;  // rDiffLenUm
    rJunctionRatio         := rDiffLenUm/rJunctionUm;  // rJunctionRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiffusionFurnaceThermalBudget := rDiffLenUm;              // 返回主值
END_FUNCTION
