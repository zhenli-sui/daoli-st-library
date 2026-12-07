(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IrrigationIntervalCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业水肥灌溉
 * 功能 (Function)       : 由土壤水量平衡算"多久灌一次、一次灌多少"。可用水 TAW =
 *                         (田持−凋萎) × 根层深度；易利用水 RAW = p × TAW，p 随作物
 *                         与 ET0 变化（ET0 大时 p 取小，不能一直用 0.5）。日耗水 =
 *                         ET0 × Kc。间隔 = RAW / 日耗水，单次灌量 = RAW × 面积。
 *                         三处常错：① 用 TAW 而不是 RAW 定间隔，灌到凋萎点才灌，
 *                         产量已损；② 忘了扣除有效降雨，雨季仍在按晴天节奏灌；
 *                         ③ 根层深度按固定 0.3 m 写死，苗期实际只有 0.1 m。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 FAO-56 第 8 章土壤水分平衡与
 *                         第 7 章 Kc 独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 深度 m、含水率体积比；灌溉效率 <0.3 视为系统异常置 bBad。
 *                         间隔超 30 天按 30 天截断并置 bClipped（无雨季节提示复核）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFieldCap    : REAL ｜ 田间持水量（体积含水率，如 0.32）
// [IN   ] rWiltingPt   : REAL ｜ 凋萎点（如 0.12）
// [IN   ] rRootDepthM  : REAL ｜ 有效根层深度 m
// [IN   ] rDepletionP  : REAL ｜ 允许消耗比例 p（0.3~0.7）
// [IN   ] rKc          : REAL ｜ 作物系数
// [IN   ] rEt0Mm       : REAL ｜ 参考蒸散 mm/d
// [IN   ] rRainEffMm   : REAL ｜ 有效降雨 mm/d
// [IN   ] rAreaM2      : REAL ｜ 灌溉面积 m2
// [IN   ] rEffFrac     : REAL ｜ 灌溉水利用系数（滴灌 0.9，喷灌 0.75）
// [OUT  ] rTawMm       : REAL ｜ 总可用水 mm
// [OUT  ] rRawMm       : REAL ｜ 易利用水 mm
// [OUT  ] rDailyUseMm  : REAL ｜ 日耗水 mm/d
// [OUT  ] rIntervalDay : REAL ｜ 灌溉间隔 天
// [OUT  ] rVolumeM3    : REAL ｜ 单次灌量 m3
// [OUT  ] bNoDemand    : BOOL ｜ 降雨已覆盖耗水，无需灌溉
// [OUT  ] bClipped     : BOOL ｜ 间隔被 30 天截断
// [OUT  ] bBad         : BOOL ｜ 参数非法
// [RET  ] 间隔 天      : REAL
// 计算口径 / formula: TAW=(θfc-θwp)*root*1000；RAW=p*TAW；日耗=ET0*Kc-雨；
//                     间隔=RAW/日耗；单次灌量=RAW*面积/1000/效率
// 调用示例 / usage: r := FC_DL_IrrigationIntervalCalc(rFieldCap := 0.32, rWiltingPt := 0.12,
//   rRootDepthM := 0.25, rDepletionP := 0.5, rKc := 0.9, rEt0Mm := 4.5, rRainEffMm := 0.0,
//   rAreaM2 := 800.0, rEffFrac := 0.9, rTawMm => rTaw, rRawMm => rRaw,
//   rDailyUseMm => rUse, rIntervalDay => rIv, rVolumeM3 => rVol, bNoDemand => bNd,
//   bClipped => bCl, bBad => bBd);
// 扫描周期 / scan:  每日一次或每小时按比例折算；纯代数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 除法已做前置校验
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_IrrigationIntervalCalc : REAL
VAR_INPUT
    rFieldCap   : REAL;
    rWiltingPt  : REAL;
    rRootDepthM : REAL;
    rDepletionP : REAL := 0.5;
    rKc         : REAL := 1.0;
    rEt0Mm      : REAL;
    rRainEffMm  : REAL := 0.0;
    rAreaM2     : REAL := 1.0;
    rEffFrac    : REAL := 0.9;
END_VAR
VAR_OUTPUT
    rTawMm       : REAL;
    rRawMm       : REAL;
    rDailyUseMm  : REAL;
    rIntervalDay : REAL;
    rVolumeM3    : REAL;
    bNoDemand    : BOOL;
    bClipped     : BOOL;
    bBad         : BOOL;
END_VAR
VAR
    rAvail : REAL;
END_VAR

FC_DL_IrrigationIntervalCalc := 0.0;
rTawMm := 0.0;
rRawMm := 0.0;
rDailyUseMm := 0.0;
rIntervalDay := 0.0;
rVolumeM3 := 0.0;
bNoDemand := FALSE;
bClipped := FALSE;
bBad := FALSE;

IF (rFieldCap <= rWiltingPt) OR (rRootDepthM <= 0.0) OR (rRootDepthM > 3.0)
   OR (rDepletionP <= 0.0) OR (rDepletionP > 1.0) OR (rKc <= 0.0)
   OR (rEt0Mm < 0.0) OR (rAreaM2 <= 0.0) OR (rEffFrac < 0.3) OR (rEffFrac > 1.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rAvail := rFieldCap - rWiltingPt;
rTawMm := rAvail * rRootDepthM * 1000.0;
rRawMm := rDepletionP * rTawMm;

rDailyUseMm := rEt0Mm * rKc - rRainEffMm;
IF rDailyUseMm <= 0.05 THEN
    bNoDemand := TRUE;
    rDailyUseMm := 0.0;
    rIntervalDay := 30.0;
    bClipped := TRUE;
    FC_DL_IrrigationIntervalCalc := rIntervalDay;
    RETURN;
END_IF;

rIntervalDay := rRawMm / rDailyUseMm;
IF rIntervalDay > 30.0 THEN
    rIntervalDay := 30.0;
    bClipped := TRUE;
END_IF;

rVolumeM3 := rRawMm * rAreaM2 / 1000.0 / rEffFrac;

FC_DL_IrrigationIntervalCalc := rIntervalDay;
END_FUNCTION
