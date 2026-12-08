(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineHullStrainMonitorSeq
 * 类型 (Type)           : FB（功能块，状态内藏）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·船体强度
 * 功能 (Function)       :
 *   船体总纵强度应变监测：跟踪峰值应变并累计超限时长。
 *   为什么必须记"超限时长"而不只是报警位：波浪砰击是毫秒级脉冲，瞬时超限无害；
 *   真正伤船体的是持续超限（≥数秒）造成的低周疲劳。累计时长才是入级检验的依据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 只统计不控制；bReset 由航次开始或人工确认时置位
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fStrainUe      : REAL                     ｜ 实测应变 µε（-3000..3000）
// [IN  ] fLimitUe       : REAL                     ｜ 许用应变 µε（100..2000）
// [IN  ] fDtS           : REAL                     ｜ 本周期时长 s（0.05..2.0）
// [IN  ] bReset         : BOOL                     ｜ 清零（航次开始）
// [OUT ] fPeakUe        : REAL                     ｜ 本次航次峰值 µε
// [OUT ] fExceedSec     : REAL                     ｜ 累计超限秒
// [OUT ] bOverLimit     : BOOL                     ｜ 当前超限
// [LOC ] fAbsUe         : REAL                     ｜ 应变绝对值
// 计算口径 / formula:
//   峰值保持 + 超限秒累计；bOverLimit = |ε| > ε_limit
// 调用示例 / usage:
//   r := FB_DL_MarineHullStrainMonitorSeq(fStrainUe := 820.0, fLimitUe := 700.0, fDtS := 0.5,
//                bReset := TRUE, fPeakUe => 820.0, fExceedSec => 0.5,
//                bOverLimit => TRUE);
//   // 820 µε 超 700 µε 限值，单周期 0.5 s → 峰值 820、超限累计 0.5 s → fPeakUe=820.0；fExceedSec=0.5；bOverLimit=TRUE
// 扫描周期 / scan:  每 0.1~0.5 s 调用（砰击脉冲需 ≥10 Hz 采样）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineHullStrainMonitorSeq
VAR_INPUT
    fStrainUe      : REAL                      ;  // 实测应变 µε（-3000..3000） / measured strain
    fLimitUe       : REAL                      ;  // 许用应变 µε（100..2000） / allowable strain
    fDtS           : REAL                      ;  // 本周期时长 s（0.05..2.0） / sample period
    bReset         : BOOL                      ;  // 清零（航次开始） / reset
END_VAR
VAR_OUTPUT
    fPeakUe        : REAL                      ;  // 本次航次峰值 µε / peak strain
    fExceedSec     : REAL                      ;  // 累计超限秒 / accumulated exceed seconds
    bOverLimit     : BOOL                      ;  // 当前超限 / currently over limit
END_VAR
VAR
    fAbsUe         : REAL                      ;  // 应变绝对值 / absolute strain
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
IF bReset THEN
    fPeakUe := 0.0;
    fExceedSec := 0.0;
END_IF;

fAbsUe := fStrainUe;
IF fAbsUe < 0.0 THEN fAbsUe := -fAbsUe; END_IF;

// 峰值保持（按绝对值）
IF fAbsUe > fPeakUe THEN fPeakUe := fAbsUe; END_IF;

// 超限判定与时长累计
bOverLimit := fAbsUe > fLimitUe;
IF bOverLimit AND fDtS > 0.0 THEN
    fExceedSec := fExceedSec + fDtS;
END_IF;
END_FUNCTION_BLOCK
