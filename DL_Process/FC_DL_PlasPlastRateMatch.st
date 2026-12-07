(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasPlastRateMatch
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   塑化能力与成型周期的匹配判定。
 *     塑化时间 = 单模质量 / 螺杆塑化率；若塑化时间超过（冷却 + 余量），
 *     则周期被塑化段拉长——此时继续加冷却水、降模温都不会提速，必须换大螺杆或提高背压转速。
 *     现场判断依据：螺杆在开模前已完成计量（料垫到位），否则就是塑化受限。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 质量 g、塑化率 g/s、时间 s；周期 = 塑化 + 冷却 + 余量
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fShotMass      : REAL                   ｜ 单模注射质量 g
// [IN  ] fPlastRate     : REAL                   ｜ 螺杆塑化率 g/s
// [IN  ] fCoolSec       : REAL                   ｜ 冷却时间 s
// [IN  ] fMarginSec     : REAL                   ｜ 开合模与顶出余量 s
// [OUT ] fPlastSec      : REAL                   ｜ 塑化时间 s
// [OUT ] fCycleSec      : REAL                   ｜ 成型周期 s
// [OUT ] bRateLimited   : BOOL                   ｜ 塑化段为瓶颈
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: plast = shot/rate ；cycle = plast + cool + margin ；瓶颈判 plast > cool + margin
// 调用示例 / usage:
//   bV := FC_DL_PlasPlastRateMatch(fShotMass := 58.0, fPlastRate := 22.0, fCoolSec := 8.9,
//             fMarginSec := 3.0, fPlastSec => fP, fCycleSec => fC, bRateLimited => bL, bOk => bOk);
//     // 塑化 2.64 s ＜ 11.9 s，未受限；周期 14.5 s
// 扫描周期 / scan:  换模或调背压/转速后一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasPlastRateMatch : BOOL
VAR_INPUT
    fShotMass      : REAL                  ;  // 单模注射质量 g / Shot mass in grams
    fPlastRate     : REAL                  ;  // 螺杆塑化率 g/s / Screw plasticising rate in grams per second
    fCoolSec       : REAL                  ;  // 冷却时间 s / Cooling time in seconds
    fMarginSec     : REAL                  ;  // 开合模与顶出余量 s / Mould open-close and ejection margin in seconds
END_VAR
VAR_OUTPUT
    fPlastSec      : REAL                  ;  // 塑化时间 s / Plasticising time in seconds
    fCycleSec      : REAL                  ;  // 成型周期 s / Resulting cycle time in seconds
    bRateLimited   : BOOL                  ;  // 塑化段为瓶颈 / Plasticising is the bottleneck
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_PLAS_TINY         : REAL       := 0.001         ;  // 微小量哨兵 / Tiny sentinel
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasPlastRateMatch := FALSE;
bOk := FALSE; bRateLimited := FALSE;
fPlastSec := 0.0; fCycleSec := 0.0;

(* 段 1：全域闸 *)
IF (fShotMass <= 0.0) OR (fShotMass > 20000.0) THEN RETURN; END_IF;   // 注射质量越界 / Shot mass out of range
IF (fPlastRate < 0.05) OR (fPlastRate > 200.0) THEN RETURN; END_IF;   // 塑化率越界 / Rate out of range
IF (fCoolSec < 0.0) OR (fCoolSec > 900.0) THEN RETURN; END_IF;        // 冷却时间越界 / Cooling out of range
IF (fMarginSec < 0.0) OR (fMarginSec > 120.0) THEN RETURN; END_IF;    // 余量越界 / Margin out of range

(* 段 2：计算 *)
fPlastSec := fShotMass / fPlastRate;                                  // 塑化时间 / Plasticising time
fCycleSec := fPlastSec + fCoolSec + fMarginSec;                       // 周期 / Cycle
bRateLimited := fPlastSec > (fCoolSec + fMarginSec);                  // 塑化大于其余段即瓶颈 / Rate-limited flag
bOk := TRUE;
FC_DL_PlasPlastRateMatch := bOk;

END_FUNCTION
