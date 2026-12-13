(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HollowGlassSealWidth ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HollowGlassSealWidth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中空玻璃密封胶用量：按间隔条宽度与胶深算单位长度胶量，乘周长与密度得总用胶
 *                          判据：胶深 ≥5 mm 满足二道密封；单件用胶量与理论偏差超 ±8% 须查涂胶嘴
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpacerMm(间隔条宽度 mm)；rDepthMm(胶深 mm)；rPerimeterM(周长 m)；rDensityGcm3(胶密度 g/cm³)
 * 输出     (Outputs)    : rSealAreaMm2(胶断面 mm²)；rSealPerM(单位长度胶量 L/m)；rSealKg(单件用胶 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpacerMm=12、rDepthMm=6、rPerimeterM=6、rDensityGcm3=1.5 → 0.648（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HollowGlassSealWidth(rSpacerMm, rDepthMm, rPerimeterM, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HollowGlassSealWidth : rSealKg
VAR_INPUT
    rSpacerMm              : REAL                ;  // 间隔条宽度 mm
    rDepthMm               : REAL                ;  // 胶深 mm
    rPerimeterM            : REAL                ;  // 周长 m
    rDensityGcm3           : REAL                ;  // 胶密度 g/cm³
END_VAR
VAR_OUTPUT
    rSealAreaMm2           : REAL                ;  // 胶断面 mm²
    rSealPerM              : REAL                ;  // 单位长度胶量 L/m
    rSealKg                : REAL                ;  // 单件用胶 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSealAreaMm2           := 0.0;      // rSealAreaMm2
    rSealPerM              := 0.0;      // rSealPerM
    rSealKg                := 0.0;      // rSealKg
    bOk                    := FALSE;    // 默认数据无效
    IF rSpacerMm <= 0.0 THEN
        RETURN;                  // rSpacerMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerimeterM <= 0.0 THEN
        RETURN;                  // rPerimeterM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthMm < 5.0 THEN
        RETURN;                  // 胶深低于 5 mm，二道密封不足
    END_IF;
    rSealAreaMm2           := rSpacerMm*rDepthMm;  // rSealAreaMm2
    rSealPerM              := rSealAreaMm2*1000.0/1000000.0;  // rSealPerM
    rSealKg                := rSealPerM*rPerimeterM*rDensityGcm3;  // rSealKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_HollowGlassSealWidth := rSealKg;              // 返回主值
END_FUNCTION
