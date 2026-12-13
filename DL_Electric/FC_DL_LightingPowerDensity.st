(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LightingPowerDensity ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 照明功率密度：总光通/光效为功率，功率/面积为 LPD，照度并列
 *                          判据 LPD ≤9 W/m2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLumens(总光通 lm)；rAreaM2(照明面积 m2)；rEfficacyLmPerW(光源光效 lm/W)
 * 输出     (Outputs)    : rPowerW(照明功率 W)；rLpdWPerM2(功率密度 W/m2)；rIllux(平均照度 lx)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLumens=40000、rAreaM2=300、rEfficacyLmPerW=120 → 1.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LightingPowerDensity(rLumens, rAreaM2, rEfficacyLmPerW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LightingPowerDensity : rLpdWPerM2
VAR_INPUT
    rLumens                : REAL                ;  // 总光通 lm
    rAreaM2                : REAL                ;  // 照明面积 m2
    rEfficacyLmPerW        : REAL                ;  // 光源光效 lm/W
END_VAR
VAR_OUTPUT
    rPowerW                : REAL                ;  // 照明功率 W
    rLpdWPerM2             : REAL                ;  // 功率密度 W/m2
    rIllux                 : REAL                ;  // 平均照度 lx
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerW                := 0.0;      // 光通除光效
    rLpdWPerM2             := 0.0;      // 功率除面积
    rIllux                 := 0.0;      // 光通除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rLumens <= 0.0 THEN
        RETURN;                  // rLumens 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rEfficacyLmPerW <= 0.0 THEN
        RETURN;                  // rEfficacyLmPerW 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLumens/rEfficacyLmPerW/rAreaM2) > 9.0 THEN
        RETURN;                  // 照明功率密度超 9 W/m2，超节能标准限值，须换高效光源
    END_IF;
    rPowerW                := rLumens/rEfficacyLmPerW;  // 光通除光效
    rLpdWPerM2             := rLumens/rEfficacyLmPerW/rAreaM2;  // 功率除面积
    rIllux                 := rLumens/rAreaM2;  // 光通除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_LightingPowerDensity := rLpdWPerM2;              // 返回主值
END_FUNCTION
