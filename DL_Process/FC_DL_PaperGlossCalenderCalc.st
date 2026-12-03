(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperGlossCalenderCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 压光）
 * 功能 (Function)       : 压光后光泽度预测。压光提升光泽靠三件事同时到位：线压把
 *                         涂层压平、辊温让胶乳软化、停留时间（车速的倒数）让变形
 *                         充分。三者是"乘积饱和"关系，不是相加关系——单独把线压
 *                         拉到最高而辊温不够，光泽只涨一点点；反过来辊温够了而
 *                         线压不足，光泽也不动。因此用"可达增益 × 三个饱和因子"
 *                         的结构而不是线性叠加，否则现场按线性模型调参永远调不到
 *                         目标值。
 *                         三个因子里线压用 Michaelis 饱和式（半值线压 40 kN/m），
 *                         辊温用 60~110°C 的线性爬升段（低于 60 胶乳不软化，
 *                         高于 110 已到粘辊边缘），车速用 600 m/min 以上按反比
 *                         衰减并设 0.72 地板（再低就无法解释实际仍能出光泽）。
 *                         预测值不得越过工艺上限（rMaxGloss）：越过说明参数组合
 *                         已超出标定区间，截到上限但不判合格，改为 1 级提示复核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《涂布加工纸》压光整饰章
 *                         （线压-辊温-车速对光泽的饱和影响）；饱和式与地板值
 *                         为现场标定口径的独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与 LIMIT。
 * 接口约定 (Contract)   : 光泽 %（75° 角），线压 kN/m，温度 °C，车速 m/min。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBaseGloss     : REAL ｜ 压光前光泽 %
// [IN   ] rMaxGloss     : REAL ｜ 该纸种压光光泽上限 %（工艺给定）
// [IN   ] rNipLoadKNm    : REAL ｜ 压区线压 kN/m
// [IN   ] rRollTempC     : REAL ｜ 压光辊面温度 °C
// [IN   ] rSpeedMpm      : REAL ｜ 车速 m/min
// [IN   ] rTargetGloss   : REAL ｜ 目标光泽 %
// [OUT  ] rGlossPct      : REAL ｜ 预测光泽 %
// [OUT  ] rGainPct       : REAL ｜ 相对压光前增益 %
// [OUT  ] rLoadFactor    : REAL ｜ 线压饱和因子 -
// [OUT  ] rTempFactor    : REAL ｜ 辊温因子 -
// [OUT  ] rSpeedFactor   : REAL ｜ 车速因子 -
// [OUT  ] nLevel         : INT  ｜ 0 达标 1 边缘或超标定 2 入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 预测光泽 %     : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   线压因子 = 线压/(线压+40)；辊温因子 = LIMIT(0.45, 0.45+(辊温−60)/50, 1.0)
//   车速因子 = 车速≤600 取 1.0，否则 LIMIT(0.72, 600/车速, 1.0)
//   增益 = (上限 − 压光前) × 三因子之积；光泽 = 压光前 + 增益，越上限截断
// 调用示例 / usage:
//   rG := FC_DL_PaperGlossCalenderCalc(rBaseGloss := 28.0, rMaxGloss := 68.0,
//           rNipLoadKNm := 65.0, rRollTempC := 95.0, rSpeedMpm := 750.0,
//           rTargetGloss := 58.0, rGlossPct => rGp, rGainPct => rGn,
//           rLoadFactor => rLf, rTempFactor => rTf, rSpeedFactor => rSf,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 中周期（2~5 s；与光泽仪采样同步）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  LIMIT 为标准内建，无平台扩展依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperGlossCalenderCalc : REAL
VAR_INPUT
    rBaseGloss   : REAL;   // 压光前光泽 [%] / Gloss before calender [%]
    rMaxGloss    : REAL;   // 工艺上限 [%] / Process max gloss [%]
    rNipLoadKNm  : REAL;   // 线压 [kN/m] / Linear load [kN/m]
    rRollTempC   : REAL;   // 辊温 [C] / Roll temperature [C]
    rSpeedMpm    : REAL;   // 车速 [m/min] / Web speed [m/min]
    rTargetGloss : REAL;   // 目标光泽 [%] / Target gloss [%]
END_VAR
VAR_OUTPUT
    rGlossPct   : REAL;   // 预测光泽 [%] / Predicted gloss [%]
    rGainPct    : REAL;   // 增益 [%] / Gloss gain [%]
    rLoadFactor : REAL;   // 线压因子 [-] / Load factor
    rTempFactor : REAL;   // 辊温因子 [-] / Temperature factor
    rSpeedFactor: REAL;   // 车速因子 [-] / Speed factor
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR
    rGainMax : REAL;   // 可达增益 [%] / Achievable gain [%]
    rF       : REAL;   // 因子临时 [%] / Factor temp
END_VAR
VAR CONSTANT
    DL_BIG      : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS      : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_NIP_HALF : REAL := 40.0;     // 半值线压 [kN/m] / Half-value nip load
    DL_T_LO     : REAL := 60.0;     // 软化起始温度 [C] / Softening start
    DL_T_HI     : REAL := 110.0;    // 软化饱和温度 [C] / Softening saturation
    DL_T_STICK  : REAL := 140.0;    // 粘辊预警温度 [C] / Sticking warning
    DL_V_REF    : REAL := 600.0;    // 参考车速 [m/min] / Reference speed
    DL_SF_FLOOR : REAL := 0.72;     // 车速因子地板 [-] / Speed factor floor
    DL_TOL      : REAL := 2.0;      // 达标容差 [%] / Pass tolerance [%]
    DL_TF_FLOOR : REAL := 0.45;     // 辊温因子地板 [-] / Temperature factor floor
END_VAR

// 段 1｜预置
FC_DL_PaperGlossCalenderCalc := -1.0;
rGlossPct := 0.0;
rGainPct := 0.0;
rLoadFactor := 0.0;
rTempFactor := 0.0;
rSpeedFactor := 0.0;
nLevel := 0;
bBad := FALSE;
rGainMax := 0.0;
rF := 0.0;

// 段 2｜非有限拦截
IF NOT (rBaseGloss > -DL_BIG AND rBaseGloss < DL_BIG)
   OR NOT (rMaxGloss > -DL_BIG AND rMaxGloss < DL_BIG)
   OR NOT (rNipLoadKNm > -DL_BIG AND rNipLoadKNm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rRollTempC > -DL_BIG AND rRollTempC < DL_BIG)
   OR NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG)
   OR NOT (rTargetGloss > -DL_BIG AND rTargetGloss < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBaseGloss < 0.0) OR (rBaseGloss > 100.0) OR (rMaxGloss > 100.0) THEN
    bBad := TRUE;   // 光泽以 100 为上限（镜面），越界即量纲错
    nLevel := 2;
    RETURN;
END_IF;
IF (rNipLoadKNm < 0.0) OR (rSpeedMpm <= DL_EPS) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rMaxGloss < rBaseGloss THEN
    bBad := TRUE;   // 上限低于来料，参数表填错（压光不可能降低光泽上限）
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜线压饱和因子（Michaelis 型：半值线压处取 0.5）
rLoadFactor := rNipLoadKNm / (rNipLoadKNm + DL_NIP_HALF);

// 段 5｜辊温因子：60°C 以下胶乳不软化取地板，60~110 线性爬升，110 以上饱和
IF rRollTempC <= DL_T_LO THEN
    rTempFactor := DL_TF_FLOOR;
ELSIF rRollTempC >= DL_T_HI THEN
    rTempFactor := 1.0;
ELSE
    rTempFactor := DL_TF_FLOOR + (rRollTempC - DL_T_LO) / (DL_T_HI - DL_T_LO) * (1.0 - DL_TF_FLOOR);
END_IF;

// 段 6｜车速因子：停留时间反比，设地板防止高速段算出非物理低值
IF rSpeedMpm <= DL_V_REF THEN
    rSpeedFactor := 1.0;
ELSE
    rF := DL_V_REF / rSpeedMpm;
    rSpeedFactor := LIMIT(DL_SF_FLOOR, rF, 1.0);
END_IF;

// 段 7｜增益 = 可达增益 × 三因子积（乘积饱和，不做线性叠加）
rGainMax := rMaxGloss - rBaseGloss;
rGainPct := rGainMax * rLoadFactor * rTempFactor * rSpeedFactor;
rGlossPct := rBaseGloss + rGainPct;

// 段 8｜越上限截断并提示复核（越限说明参数在标定区间外，不作合格判定）
IF rGlossPct > rMaxGloss THEN
    rGlossPct := rMaxGloss;
    rGainPct := rGlossPct - rBaseGloss;
    nLevel := 1;
END_IF;
IF rRollTempC > DL_T_STICK THEN
    nLevel := 1;   // 超 140°C 粘辊与涂层剥离风险，光泽再高也不可取
END_IF;

// 段 9｜达标判定（只在未提示复核时评级）
IF nLevel = 0 THEN
    IF rGlossPct < (rTargetGloss - DL_TOL) THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_PaperGlossCalenderCalc := rGlossPct;
END_FUNCTION
