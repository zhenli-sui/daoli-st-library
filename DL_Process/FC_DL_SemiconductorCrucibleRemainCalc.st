(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorCrucibleRemainCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·坩埚余量
 * 功能 (Function)       :
 *   坩埚剩余料量与低位判定。
 *     pct = remain/start × 100 ；bLow = remain < min
 *   为什么低位阈值不能按百分比给：小投料（30 kg）与大投料（250 kg）的
 *   绝对安全余量都约 8~10 kg（防露埚底），按百分比会在小投料时提前停炉、
 *   大投料时来不及收尾。故 min 用绝对 kg 作输入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : remain 由称重或拉速积分给出；min 为绝对安全余量
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRemainKg      : REAL                     ｜ 剩余料 kg（0..400）
// [IN  ] fStartKg       : REAL                     ｜ 投料量 kg（1..400）
// [IN  ] fMinKg         : REAL                     ｜ 安全余量 kg（1..50）
// [OUT ] fRemainPct     : REAL                     ｜ 剩余百分比 %
// [OUT ] bLow           : BOOL                     ｜ 低位
// [LOC ] fP             : REAL                     ｜ 限幅百分比
// 计算口径 / formula:
//   pct = remain/start×100；bLow = remain < min
// 调用示例 / usage:
//   r := FC_DL_SemiconductorCrucibleRemainCalc(fRemainKg := 8.5, fStartKg := 120.0, fMinKg := 10.0,
//                fRemainPct => 7.0833, bLow => TRUE);
//   // 剩 8.5 kg / 投 120 kg，安全余量 10 kg → 7.08%，低位 → fRemainPct=7.0833；bLow=TRUE
// 扫描周期 / scan:  每 10 s 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorCrucibleRemainCalc : BOOL
VAR_INPUT
    fRemainKg      : REAL                      ;  // 剩余料 kg（0..400） / remaining
    fStartKg       : REAL                      ;  // 投料量 kg（1..400） / charge weight
    fMinKg         : REAL                      ;  // 安全余量 kg（1..50） / safety margin
END_VAR
VAR_OUTPUT
    fRemainPct     : REAL                      ;  // 剩余百分比 % / remaining percent
    bLow           : BOOL                      ;  // 低位 / low
END_VAR
VAR
    fP             : REAL                      ;  // 限幅百分比 / clamped percent
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
IF fStartKg > 0.0 THEN
    fP := fRemainKg / fStartKg * 100.0;
ELSE
    fP := 0.0;
END_IF;
IF fP < 0.0 THEN fP := 0.0; END_IF;

fRemainPct := fP;
bLow := fRemainKg < fMinKg;

FC_DL_SemiconductorCrucibleRemainCalc := bLow;
END_FUNCTION
