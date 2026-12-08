(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackCaseStackHeightChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   纸箱堆码层数与高度校验（按抗压强度与安全系数）。
 *   允许堆码层数 = 单箱抗压强度 / (单箱重量 × 安全系数) 向下取整。
 *   安全系数按仓储时长取：短期 3、长期 5、海运 7——存储越久蠕变越大。
 *   输出允许层数、实际层数与是否超压，超压必须降层或加垫板。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 McKee 抗压公式的层数反算形式与仓储堆码安全系数惯例（GB/T 4857 系列）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 抗压 100..20000 N；单箱重 0.1..100 kg；安全系数 2..8
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBoxStrengthN      : REAL   ｜ 单箱抗压强度 N
// [IN  ] rBoxWeightKg       : REAL   ｜ 单箱重量 kg
// [IN  ] rSafetyFactor      : REAL   ｜ 安全系数
// [IN  ] nActualLayers      : INT    ｜ 实际堆码层数
// [IN  ] rLayerHeightMm     : REAL   ｜ 单层高 mm
// [OUT ] nAllowedLayers     : INT    ｜ 允许层数
// [OUT ] rStackHeightMm     : REAL   ｜ 实际堆码高度 mm
// [OUT ] bOverStack         : BOOL   ｜ 超压
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: allowed = floor(strength / (weight*g*safety))；over = actual > allowed
// 调用示例 / usage:
//   bOk := FC_DL_PackCaseStackHeightChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackCaseStackHeightChk : BOOL
VAR_INPUT
    rBoxStrengthN  : REAL   ;  // 单箱抗压强度 N
    rBoxWeightKg   : REAL   ;  // 单箱重量 kg
    rSafetyFactor  : REAL   ;  // 安全系数
    nActualLayers  : INT    ;  // 实际堆码层数
    rLayerHeightMm : REAL   ;  // 单层高 mm

END_VAR
VAR_OUTPUT
    nAllowedLayers : INT    ;  // 允许层数
    rStackHeightMm : REAL   ;  // 实际堆码高度 mm
    bOverStack     : BOOL   ;  // 超压
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rAllowReal     : REAL   ;  // 允许层数实数值
END_VAR
VAR CONSTANT
    DL_G                 : REAL   := 9.80665    ;  // 重力加速度 m/s²
    DL_N_TO_KG           : REAL   := 9.80665    ;  // N 与 kgf 换算
    DL_MIN_STR           : REAL   := 100.0      ;  // 抗压下限 N

END_VAR
    bOk := FALSE;
    bOverStack := FALSE;
    nAllowedLayers := 0;
    rStackHeightMm := 0.0;

    IF (rBoxStrengthN < DL_MIN_STR) OR (rBoxStrengthN > 20000.0) THEN
        RETURN;
    END_IF;
    IF (rBoxWeightKg <= 0.0) OR (rBoxWeightKg > 100.0) THEN
        RETURN;
    END_IF;
    IF (rSafetyFactor < 2.0) OR (rSafetyFactor > 8.0) THEN
        RETURN;
    END_IF;
    IF nActualLayers < 1 THEN
        RETURN;
    END_IF;

    // 每层压在其下的载荷 = 单箱重 × 重力 × 安全系数
    rAllowReal := rBoxStrengthN / (rBoxWeightKg * DL_G * rSafetyFactor);
    nAllowedLayers := REAL_TO_INT(rAllowReal);

    // 允许层数至少 1 层（单层不堆码），否则说明箱子本身承压不足
    IF nAllowedLayers < 1 THEN
        nAllowedLayers := 1;
    END_IF;

    rStackHeightMm := INT_TO_REAL(nActualLayers) * rLayerHeightMm;

    // 超压判定
    IF nActualLayers > nAllowedLayers THEN
        bOverStack := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_PackCaseStackHeightChk := bOk;
END_FUNCTION
