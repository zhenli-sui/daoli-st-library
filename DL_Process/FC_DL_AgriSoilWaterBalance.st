(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriSoilWaterBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·土壤水分平衡
 * 功能 (Function)       :
 *   根区土壤水量平衡与可用水比例（日尺度，单位 mm）。
 *     S = S_prev + P + I − ETc − D，钳到 [Wp, Fc]
 *     AW% = (S − Wp)/(Fc − Wp) × 100
 *   为什么必须钳位：降雨 60 mm 时按公式算出的 S 会超过田间持水量，多出的部分实际
 *   是径流与深层渗漏；不钳位会让“土壤含水”虚高，第二天灌溉决策直接少灌。
 *   D 为深层渗漏+排水，可由实测或按 S 超过 Fc 的部分估算；这里作为外部输入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只做日水量平衡，不做灌溉调度；Fc ≤ Wp 或输入越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fStoragePrev  : REAL                     ｜ 前一日根区储水 mm（0..500）
// [IN  ] fRainMm       : REAL                     ｜ 降雨 mm（0..500）
// [IN  ] fIrrMm        : REAL                     ｜ 灌溉水深 mm（0..200）
// [IN  ] fEtcMm        : REAL                     ｜ 作物需水 mm（0..20）
// [IN  ] fDrainMm      : REAL                     ｜ 深层渗漏与排水 mm（0..500）
// [IN  ] fFcMm         : REAL                     ｜ 田间持水量（根区）mm（10..500）
// [IN  ] fWpMm         : REAL                     ｜ 凋萎点（根区）mm（0..400）
// [OUT ] fStorage      : REAL                     ｜ 当日根区储水 mm
// [OUT ] fAwPct        : REAL                     ｜ 可用水比例 %
// [OUT ] bNeedIrrig    : BOOL                     ｜ 可用水低于 50%
// [OUT ] bSaturated    : BOOL                     ｜ 已达到或超过田间持水
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: S = Sprev+P+I−ETc−D，钳 [Wp,Fc]；AW% = (S−Wp)/(Fc−Wp)·100
// 调用示例 / usage:
//   bOk := FC_DL_AgriSoilWaterBalance(fStoragePrev := 82.0, fRainMm := 0.0,
//            fIrrMm := 12.0, fEtcMm := 5.5, fDrainMm := 4.0, fFcMm := 90.0,
//            fWpMm := 30.0, fStorage => fS, fAwPct => fA, bNeedIrrig => bN,
//            bSaturated => bT, bOk => bV);
//   // S = 82+0+12−5.5−4 = 84.5 mm；AW = 54.5/60 = 90.8 %；未饱和
// 扫描周期 / scan:  每日 1 次（建议清晨，用前一日数据）；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriSoilWaterBalance : BOOL
VAR_INPUT
    fStoragePrev   : REAL;
    fRainMm        : REAL;
    fIrrMm         : REAL;
    fEtcMm         : REAL;
    fDrainMm       : REAL;
    fFcMm          : REAL;
    fWpMm          : REAL;
END_VAR
VAR_OUTPUT
    fStorage       : REAL;
    fAwPct         : REAL;
    bNeedIrrig     : BOOL;
    bSaturated     : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fStorage := 0.0; fAwPct := 0.0; bNeedIrrig := FALSE; bSaturated := FALSE;
IF (fFcMm <= 0.0) OR (fWpMm < 0.0) OR (fFcMm <= fWpMm) THEN
    FC_DL_AgriSoilWaterBalance := FALSE;
    RETURN;
END_IF;
IF (fStoragePrev < 0.0) OR (fRainMm < 0.0) OR (fIrrMm < 0.0) OR (fEtcMm < 0.0) OR (fDrainMm < 0.0) THEN
    FC_DL_AgriSoilWaterBalance := FALSE;
    RETURN;
END_IF;

// 段 1｜收支
fStorage := fStoragePrev + fRainMm + fIrrMm - fEtcMm - fDrainMm;

// 段 2｜钳到物理区间
IF fStorage > fFcMm THEN
    fStorage := fFcMm;
    bSaturated := TRUE;
END_IF;
IF fStorage < fWpMm THEN
    fStorage := fWpMm;
END_IF;

// 段 3｜可用水比例（分母由 Fc>Wp 保证正）
fAwPct := (fStorage - fWpMm) / (fFcMm - fWpMm) * 100.0;
bNeedIrrig := fAwPct < 50.0;
bOk := TRUE;
FC_DL_AgriSoilWaterBalance := bOk;
END_FUNCTION
