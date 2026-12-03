(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumHeliumLeakCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 密封检测）
 * 功能 (Function)       : 氦检漏率的压力归一与单位换算。检漏仪读出的是"当前测试
 *                         压力下的漏率"，而判据（客户规范、GB/T 31485）通常写在
 *                         标准压力或某一单位下，两者不一致时不能直接比——漏率与
 *                         测试压力近似成正比（分子流区），把 300 kPa 下测到的
 *                         1.0E-6 atm·cc/s 直接与 100 kPa 判据 1.0E-6 比，会把
 *                         合格品判成超标三倍，现场的典型反应是"这批全漏"，然后
 *                         去堵焊道，白费一天。
 *                         第二件事是单位：国内设备多用 atm·cc/s，欧洲设备多用
 *                         mbar·L/s，两者差 1.013 倍，量级上看着几乎一样，所以
 *                         混用后没人发现——直到同一批在两台设备上判出不同结论。
 *                         本件把"归一漏率（到参考压力）"作为唯一判据量输出，
 *                         同时给出 mbar·L/s 换算值供跨设备对账，避免二次换算出错。
 *                         测试时间不参与漏率计算（漏率是速率，与积分时间无关），
 *                         但入参保留并校验，因为它必须为正——为 0 说明测试未
 *                         真正执行，此时读数无意义。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 31485 动力电池安全
 *                         要求与试验方法、氦质谱检漏分子流区漏率-压力正比关系；
 *                         压力归一与双单位输出为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 漏率 atm·cc/s，压力 kPa，时间 s。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMeasCcs      : REAL ｜ 实测漏率 atm·cc/s
// [IN   ] rTestKpa      : REAL ｜ 实测时测试压力 kPa（绝压）
// [IN   ] rRefKpa       : REAL ｜ 判据参考压力 kPa（绝压）
// [IN   ] rLimitCcs     : REAL ｜ 参考压力下的漏率上限 atm·cc/s
// [IN   ] rTestTimeS    : REAL ｜ 测试积分时间 s（校验用）
// [OUT  ] rNormCcs     : REAL ｜ 归一漏率（折到参考压力）atm·cc/s
// [OUT  ] rMbarLs      : REAL ｜ 归一漏率换算 mbar·L/s
// [OUT  ] rMarginDec   : REAL ｜ 距上限的十倍程余量（正=有余量）
// [OUT  ] nLevel       : INT  ｜ 0 合格 1 接近上限 2 超限或入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 归一漏率      : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   归一漏率 = 实测漏率 × 参考压力/测试压力（分子流区漏率正比压力）
//   mbar·L/s = atm·cc/s × 1.01325
//   十倍程余量 = log10(上限) − log10(归一漏率)，用比值判定避免对数量
// 调用示例 / usage:
//   rN := FC_DL_LithiumHeliumLeakCalc(rMeasCcs := 4.0E-7, rTestKpa := 300.0,
//           rRefKpa := 100.0, rLimitCcs := 1.0E-6, rTestTimeS := 30.0,
//           rNormCcs => rNc, rMbarLs => rMb, rMarginDec => rMg,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每只电芯检漏后；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  REAL 有效位约 7 位，1E-7 级漏率比较须留足余量，不能用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumHeliumLeakCalc : REAL
VAR_INPUT
    rMeasCcs   : REAL;   // 实测漏率 [atm*cc/s] / Measured leak rate
    rTestKpa   : REAL;   // 测试压力 [kPa] / Test pressure [kPa]
    rRefKpa    : REAL;   // 参考压力 [kPa] / Reference pressure [kPa]
    rLimitCcs  : REAL;   // 漏率上限 [atm*cc/s] / Leak limit
    rTestTimeS : REAL;   // 积分时间 [s] / Integration time [s]
END_VAR
VAR_OUTPUT
    rNormCcs   : REAL;   // 归一漏率 [atm*cc/s] / Normalized leak rate
    rMbarLs    : REAL;   // 归一漏率 [mbar*L/s] / Normalized in mbar*L/s
    rMarginDec : REAL;   // 十倍程余量 [-] / Decade margin
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;    // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-30;   // 漏率零闸（极小） / Leak-rate zero gate
    DL_UNIT  : REAL := 1.01325;   // atm*cc/s → mbar*L/s [-] / Unit factor
    DL_NEAR  : REAL := 3.0;       // 接近上限倍数 [-] / Near-limit factor
END_VAR

// 段 1｜预置
FC_DL_LithiumHeliumLeakCalc := -1.0;
rNormCcs := 0.0;
rMbarLs := 0.0;
rMarginDec := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rMeasCcs > -DL_BIG AND rMeasCcs < DL_BIG)
   OR NOT (rTestKpa > -DL_BIG AND rTestKpa < DL_BIG)
   OR NOT (rRefKpa > -DL_BIG AND rRefKpa < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rLimitCcs > -DL_BIG AND rLimitCcs < DL_BIG)
   OR NOT (rTestTimeS > -DL_BIG AND rTestTimeS < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rMeasCcs < 0.0) OR (rLimitCcs <= 0.0) THEN
    bBad := TRUE;   // 负漏率不物理；上限为零即零容忍，不能作比值判据
    nLevel := 2;
    RETURN;
END_IF;
IF (rTestKpa <= DL_EPS) OR (rRefKpa <= DL_EPS) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rTestTimeS <= 0.0 THEN
    bBad := TRUE;   // 积分时间为零：测试未执行，读数无意义
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜压力归一（漏率 ∝ 压力，折到参考压力再比判据）
rNormCcs := rMeasCcs * rRefKpa / rTestKpa;

// 段 5｜单位换算（跨设备对账用，避免现场二次换算）
rMbarLs := rNormCcs * DL_UNIT;

// 段 6｜判级：用比值而非对数量（保持 REAL 精度），余量以倍数表达
IF rNormCcs > rLimitCcs THEN
    nLevel := 2;
    rMarginDec := 0.0;   // 超限时不再给余量
    FC_DL_LithiumHeliumLeakCalc := rNormCcs;
    RETURN;
END_IF;
IF rNormCcs <= DL_EPS THEN
    rMarginDec := 99.0;  // 读数趋零（本底以下），给饱和值而不是无穷
ELSE
    rMarginDec := rLimitCcs / rNormCcs;
END_IF;
IF rNormCcs * DL_NEAR > rLimitCcs THEN
    nLevel := 1;    // 距上限不足 3 倍，检漏仪本底波动即可翻转判定
END_IF;

FC_DL_LithiumHeliumLeakCalc := rNormCcs;
END_FUNCTION
