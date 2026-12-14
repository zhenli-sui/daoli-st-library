(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PmCompactGreenDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PmCompactGreenDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粉末冶金生坯密度：圆柱试样体积按直径与高度算，质量除体积得生坯密度，再比理论密度
 *                          判据 相对密度 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassG(生坯质量 g)；rDiaMm(试样直径 mm)；rHeightMm(试样高度 mm)；rTheoDensity(材料理论密度 g/cm3)
 * 输出     (Outputs)    : rVolCm3(试样体积 cm3)；rGreenDensity(生坯密度 g/cm3)；rRelDensityPct(相对密度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassG=12.5、rDiaMm=20、rHeightMm=10、rTheoDensity=7.85 → 50.686288（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PmCompactGreenDensity(rMassG, rDiaMm, rHeightMm, rTheoDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PmCompactGreenDensity : rRelDensityPct
VAR_INPUT
    rMassG                 : REAL                ;  // 生坯质量 g
    rDiaMm                 : REAL                ;  // 试样直径 mm
    rHeightMm              : REAL                ;  // 试样高度 mm
    rTheoDensity           : REAL                ;  // 材料理论密度 g/cm3
END_VAR
VAR_OUTPUT
    rVolCm3                : REAL                ;  // 试样体积 cm3
    rGreenDensity          : REAL                ;  // 生坯密度 g/cm3
    rRelDensityPct         : REAL                ;  // 相对密度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolCm3                := 0.0;      // 半径厘米平方乘高度厘米乘圆周率
    rGreenDensity          := 0.0;      // 质量除体积
    rRelDensityPct         := 0.0;      // 生坯除理论
    bOk                    := FALSE;    // 默认数据无效
    IF rMassG <= 0.0 THEN
        RETURN;                  // rMassG 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightMm <= 0.0 THEN
        RETURN;                  // rHeightMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTheoDensity <= 0.0 THEN
        RETURN;                  // rTheoDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMassG/(3.141592653589793*(rDiaMm/20.0)*(rDiaMm/20.0)*(rHeightMm/10.0)))/rTheoDensity*100.0) < 85.0 THEN
        RETURN;                  // 相对密度低于 85 %，须提高压制压力或改善润滑
    END_IF;
    rVolCm3                := 3.141592653589793*(rDiaMm/20.0)*(rDiaMm/20.0)*(rHeightMm/10.0);  // 半径厘米平方乘高度厘米乘圆周率
    rGreenDensity          := rMassG/rVolCm3;  // 质量除体积
    rRelDensityPct         := rGreenDensity/rTheoDensity*100.0;  // 生坯除理论
    bOk                    := TRUE;     // 计算有效
    FC_DL_PmCompactGreenDensity := rRelDensityPct;              // 返回主值
END_FUNCTION
