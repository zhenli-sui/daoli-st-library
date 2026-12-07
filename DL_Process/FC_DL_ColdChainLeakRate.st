(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainLeakRate
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   压力衰减法测漏：密闭保压一段时间，由压降与容积按理想气体折出泄漏质量，再年化
 *      成"占充注量的百分比"。年化率是 F-gas 类法规的合规口径（小型系统通常 10 %/年
 *      为线），比"掉了几 bar"更可比较。注意保压期间温度必须稳定，温度每降 1 K 会带来
 *      约 0.35 % 的假压降，温度修正必须由调用方先用稳定段数据剔掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入容积、起止压力、保压时长、摩尔质量、绝对温度、充注量、年化上限；输出泄漏质量与年化率
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fVolM3         : REAL                     ｜ 被测容积 m³
// [IN  ] fP1Bar         : REAL                     ｜ 起始压力 bar
// [IN  ] fP2Bar         : REAL                     ｜ 结束压力 bar
// [IN  ] fHoldS         : REAL                     ｜ 保压时长 s
// [IN  ] fMolMassKgMol  : REAL                     ｜ 摩尔质量 kg/mol
// [IN  ] fTempK         : REAL                     ｜ 绝对温度 K
// [IN  ] fChargeKg      : REAL                     ｜ 系统充注 kg
// [IN  ] fLimitPct      : REAL                     ｜ 年化上限 %
// [OUT ] fLeakKg        : REAL                     ｜ 泄漏质量 kg
// [OUT ] fRateKgH       : REAL                     ｜ 泄漏速率 kg/h
// [OUT ] fAnnualPct     : REAL                     ｜ 年化泄漏率 %
// [OUT ] bOverLimit     : BOOL                     ｜ 超年化上限
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fDp            : REAL                     ｜ 压差中间量
// 计算口径 / formula:
//   Δm = V·(P1−P2)·1e5·M/(8.314·T)；kg/h = Δm/(t/3600)；年化 % = kg/h×8760/充注×100
// 调用示例 / usage:
//   r := FC_DL_ColdChainLeakRate(fVolM3 := 0.2, fP1Bar := 8.0, fP2Bar := 7.99,
//                fHoldS := 86400.0, fMolMassKgMol := 0.0976, fTempK := 293.0,
//                fChargeKg := 49.5, fLimitPct := 10.0, fLeakKg => 0.008,
//                fRateKgH => 0.0003, fAnnualPct => 5.9087, bOverLimit => FALSE,
//                bOk => TRUE);
//   // 24 h 掉 0.01 bar 折 8.0 g，年化 5.91 % 低于 10 % 合规线 → fLeakKg=0.008；fRateKgH=0.0003；fAnnualPct=5.9087；bOverLimit=FALSE；bOk=TRUE
// 扫描周期 / scan:  每次保压试验结束后调用一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainLeakRate : BOOL
VAR_INPUT
    fVolM3         : REAL                      ;  // 被测容积 m³ / Volume
    fP1Bar         : REAL                      ;  // 起始压力 bar / P1
    fP2Bar         : REAL                      ;  // 结束压力 bar / P2
    fHoldS         : REAL                      ;  // 保压时长 s / Hold seconds
    fMolMassKgMol  : REAL                      ;  // 摩尔质量 kg/mol / Molar mass
    fTempK         : REAL                      ;  // 绝对温度 K / Temperature K
    fChargeKg      : REAL                      ;  // 系统充注 kg / Charge
    fLimitPct      : REAL                      ;  // 年化上限 % / Limit percent
END_VAR
VAR_OUTPUT
    fLeakKg        : REAL                      ;  // 泄漏质量 kg / Leak kg
    fRateKgH       : REAL                      ;  // 泄漏速率 kg/h / Rate
    fAnnualPct     : REAL                      ;  // 年化泄漏率 % / Annual percent
    bOverLimit     : BOOL                      ;  // 超年化上限 / Over limit
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fDp            : REAL                      ;  // 压差中间量 / Delta P
END_VAR
VAR CONSTANT
    DL_CC_R                   : REAL     := 8.314            ;  // 气体常数 / Gas constant
    DL_CC_YEAR_H              : REAL     := 8760.0           ;  // 年小时数 / Hours per year
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainLeakRate := FALSE;
fLeakKg := 0.0; fRateKgH := 0.0; fAnnualPct := 0.0; bOverLimit := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF fVolM3 <= 0.0 THEN RETURN; END_IF;
IF fHoldS <= 0.0 THEN RETURN; END_IF;
IF fP2Bar < 0.0 THEN RETURN; END_IF;
IF fP1Bar <= fP2Bar THEN RETURN; END_IF;
IF fMolMassKgMol <= 0.0 THEN RETURN; END_IF;
IF fTempK <= 200.0 THEN RETURN; END_IF;
IF fChargeKg <= 0.0 THEN RETURN; END_IF;

(* 段 2：压降 → 泄漏质量（bar → Pa 乘 1e5） *)
fDp := fP1Bar - fP2Bar;
fLeakKg := fVolM3 * fDp * 1.0E5 * fMolMassKgMol / (DL_CC_R * fTempK);

(* 段 3：速率与年化 *)
fRateKgH := fLeakKg / (fHoldS / 3600.0);
fAnnualPct := fRateKgH * DL_CC_YEAR_H / fChargeKg * 100.0;

(* 段 4：合规判定 *)
bOverLimit := fAnnualPct > fLimitPct;
bOk := TRUE;
FC_DL_ColdChainLeakRate := bOverLimit;
END_FUNCTION
