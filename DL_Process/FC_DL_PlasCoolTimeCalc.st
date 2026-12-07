(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasCoolTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   一维平板冷却时间估算（Ballman 解析式）：
 *     t = s²/(π²·α) · ln[ (4/π)·(Tm−Tw)/(Te−Tw) ]。
 *     为什么用 ln 而不是简单平方律：脱模温度越接近模温，冷却时间不是线性增长而是对数发散，
 *     平方律 K·s² 在 Te 接近 Tw 时会低估 30% 以上，现场表现为"按经验公式算的冷却时间总粘模"。
 *     α 取材料热扩散率（mm²/s），PC 约 0.09、PP 约 0.07、PA66 约 0.10。
 *     本件只算冷却段，不含开合模、顶出、取件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 壁厚 mm、热扩散 mm²/s；脱模温度必须高于模温
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fWallMm        : REAL                   ｜ 制品最厚壁 mm
// [IN  ] fDiffus        : REAL                   ｜ 热扩散率 mm²/s
// [IN  ] fMeltC         : REAL                   ｜ 熔体温度 ℃
// [IN  ] fMoldC         : REAL                   ｜ 模温 ℃
// [IN  ] fEjectC        : REAL                   ｜ 脱模温度 ℃
// [OUT ] fCoolSec       : REAL                   ｜ 冷却时间 s
// [OUT ] fCoolPerMm     : REAL                   ｜ 单位壁厚冷却时间 s/mm
// [OUT ] bTight         : BOOL                   ｜ 冷却时间超 60 s（需优化水路）
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fArg           : REAL                   ｜ ln 自变量中间量
// 计算口径 / formula: t = s²/(π²·α)·ln[(4/π)·(Tm−Tw)/(Te−Tw)]
// 调用示例 / usage:
//   bV := FC_DL_PlasCoolTimeCalc(fWallMm := 2.0, fDiffus := 0.09, fMeltC := 230.0,
//             fMoldC := 60.0, fEjectC := 90.0,
//             fCoolSec => fT, fCoolPerMm => fTP, bTight => bTi, bOk => bOk);
//     // 4/(π²×0.09)=4.5；ln(1.273×5.667)=1.977；t≈8.9 s
// 扫描周期 / scan:  工艺参数变更或换模时一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasCoolTimeCalc : BOOL
VAR_INPUT
    fWallMm        : REAL                  ;  // 制品最厚壁 mm / Thickest wall in millimetres
    fDiffus        : REAL                  ;  // 热扩散率 mm²/s / Thermal diffusivity in square millimetres per second
    fMeltC         : REAL                  ;  // 熔体温度 ℃ / Melt temperature in Celsius
    fMoldC         : REAL                  ;  // 模温 ℃ / Mould temperature in Celsius
    fEjectC        : REAL                  ;  // 脱模温度 ℃ / Ejection temperature in Celsius
END_VAR
VAR_OUTPUT
    fCoolSec       : REAL                  ;  // 冷却时间 s / Cooling time in seconds
    fCoolPerMm     : REAL                  ;  // 单位壁厚冷却时间 s/mm / Cooling time per millimetre
    bTight         : BOOL                  ;  // 冷却时间超 60 s（需优化水路） / Cooling longer than 60 s,水路 needs review
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fArg           : REAL                  ;  // ln 自变量中间量 / Logarithm argument
END_VAR
VAR CONSTANT
    DL_PI                : REAL       := 3.14159265    ;  // 圆周率 / Pi
    DL_COOL_MAX          : REAL       := 900.0         ;  // 冷却时间上限 s / Cooling time upper bound in seconds
    DL_PLAS_TINY         : REAL       := 0.001         ;  // 微小量哨兵 / Tiny sentinel
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasCoolTimeCalc := FALSE;
bOk := FALSE; bTight := FALSE;
fCoolSec := 0.0; fCoolPerMm := 0.0;

(* 段 1：全域闸 *)
IF (fWallMm < 0.3) OR (fWallMm > 20.0) THEN RETURN; END_IF;      // 壁厚越界 / Wall out of range
IF (fDiffus < 0.04) OR (fDiffus > 0.30) THEN RETURN; END_IF;     // 热扩散率越界 / Diffusivity out of range
IF (fMeltC < 150.0) OR (fMeltC > 420.0) THEN RETURN; END_IF;     // 熔体温度越界 / Melt temperature out of range
IF (fMoldC < 15.0) OR (fMoldC > 200.0) THEN RETURN; END_IF;      // 模温越界 / Mould temperature out of range
IF (fEjectC < 30.0) OR (fEjectC > 300.0) THEN RETURN; END_IF;    // 脱模温度越界 / Ejection temperature out of range

(* 段 2：物理一致性闸——脱模必须高于模温，熔体必须高于脱模 *)
IF (fEjectC - fMoldC) < 1.0 THEN RETURN; END_IF;                 // 无冷却温差 / No cooling gradient
IF (fMeltC - fEjectC) < 1.0 THEN RETURN; END_IF;                 // 熔体未过热 / Melt not hotter than ejection

(* 段 3：计算 *)
fArg := (4.0 / DL_PI) * (fMeltC - fMoldC) / (fEjectC - fMoldC);
IF fArg <= 1.0 + DL_PLAS_TINY THEN RETURN; END_IF;               // ln 自变量必须 >1 / Logarithm argument must exceed one
fCoolSec := (fWallMm * fWallMm) / (DL_PI * DL_PI * fDiffus) * LN(fArg);
IF fCoolSec < 0.0 THEN fCoolSec := 0.0; END_IF;                  // 数值兜底 / Numeric floor
IF fCoolSec > DL_COOL_MAX THEN fCoolSec := DL_COOL_MAX; END_IF;  // 上限钳位 / Upper clamp
fCoolPerMm := fCoolSec / fWallMm;                                // 单位壁厚冷却时间 / Per millimetre
bTight := fCoolSec > 60.0;                                       // 超 60 s 提示优化水路 / Water circuit review flag
bOk := TRUE;
FC_DL_PlasCoolTimeCalc := bOk;

END_FUNCTION
