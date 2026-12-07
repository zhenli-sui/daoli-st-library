(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassCoatingThicknessCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（镀膜膜厚）
 * 功能 (Function)       : 由可见光透过率反算镀膜层厚度（消光法）。膜层越厚吸收越多，
 *                         透过率按布格尔-朗伯定律指数衰减 T=exp(−αd)，故 d=−ln(T)/α。
 *                         该式忽略膜面反射，得到的绝对厚度会有系统偏薄，但用于同一条线
 *                         同一工艺的**档位判定与趋势**足够；要出报告级绝对厚度须用椭偏仪。
 *                         此处明确标注为工程估算，不做绝对量对外承诺。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Beer-Lambert 吸收定律与
 *                         ISO 9050 可见光透射比测定口径；消光系数由工艺标定给出。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；LN 为标准函数。
 * 接口约定 (Contract)   : 透过率 %(1~100)，消光系数 1/cm，厚度 nm。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTransPct  : REAL ｜ 可见光透过率 %（须 0<T<=100）
// [IN   ] rAlphaPerCm: REAL ｜ 膜层消光系数 1/cm（工艺标定值）
// [IN   ] rTargetNm  : REAL ｜ 目标膜厚 nm
// [IN   ] rTolNm     : REAL ｜ 膜厚允差 nm
// [OUT  ] rThkNm     : REAL ｜ 反算膜厚 nm
// [OUT  ] rDevNm     : REAL ｜ 与目标偏差 nm（正=偏厚）
// [OUT  ] nLevel     : INT  ｜ 0 合格 1 接近上限 2 超差
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 膜厚       : REAL ｜ nm，非法时返回 -1.0
// 计算口径 / formula: T分率=rTrans/100；d_cm=−LN(T)/α；d_nm=d_cm×1e7
// 调用示例 / usage:
//   rD := FC_DL_GlassCoatingThicknessCalc(rTransPct := 42.0, rAlphaPerCm := 2100.0,
//           rTargetNm := 40.0, rTolNm := 5.0, rThkNm => rTk, rDevNm => rDv,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每卷/每批在线测点读数后调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；单层吸收膜口径，多层干涉膜须用光谱拟合另件
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassCoatingThicknessCalc : REAL
VAR_INPUT
    rTransPct   : REAL;   // 透过率 [%] / Transmittance [%]
    rAlphaPerCm : REAL;   // 消光系数 [1/cm] / Extinction coefficient [1/cm]
    rTargetNm   : REAL;   // 目标膜厚 [nm] / Target thickness [nm]
    rTolNm      : REAL;   // 允差 [nm] / Tolerance [nm]
END_VAR
VAR_OUTPUT
    rThkNm : REAL;   // 反算膜厚 [nm] / Computed thickness [nm]
    rDevNm : REAL;   // 偏差 [nm] / Deviation [nm]
    nLevel : INT;    // 等级 / Level
    bBad   : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rT      : REAL;   // 透过率分率 [-] / Transmittance fraction [-]
    rAbs    : REAL;   // 吸光度 [-] / Absorbance [-]
    rThkCm  : REAL;   // 厚度 [cm] / Thickness [cm]
    rAbsDev : REAL;   // 偏差绝对值 [nm] / Absolute deviation [nm]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_NM_CM  : REAL := 1.0E7;    // cm→nm 换算 [-] / cm to nm factor
    DL_NEAR   : REAL := 0.8;      // 近限系数 [-] / Near-limit factor
END_VAR

// 段 1｜预置
FC_DL_GlassCoatingThicknessCalc := -1.0;
rThkNm := 0.0;
rDevNm := 0.0;
nLevel := 0;
bBad := FALSE;
rT := 0.0;
rAbs := 0.0;
rThkCm := 0.0;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rTransPct > -DL_BIG AND rTransPct < DL_BIG)
   OR NOT (rAlphaPerCm > -DL_BIG AND rAlphaPerCm < DL_BIG)
   OR NOT (rTargetNm > -DL_BIG AND rTargetNm < DL_BIG)
   OR NOT (rTolNm > -DL_BIG AND rTolNm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：透过率须 (0,100]，消光系数为正（否则 -ln(T)/α 变负厚度）
IF (rTransPct <= 0.0) OR (rTransPct > 100.0) THEN
    bBad := TRUE;   // T=0 时 ln 发散，T>100 物理不可能
    RETURN;
END_IF;
IF rAlphaPerCm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTargetNm <= 0.0) OR (rTolNm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜消光法反算
rT := rTransPct / 100.0;
rAbs := -LN(rT);            // T=1 时吸光度 0，厚度 0，属合法极限
rThkCm := rAbs / rAlphaPerCm;
rThkNm := rThkCm * DL_NM_CM;

// 段 5｜偏差与分级（正偏厚；取绝对值判档，符号保留供上层显示方向）
rDevNm := rThkNm - rTargetNm;
rAbsDev := rDevNm;
IF rAbsDev < 0.0 THEN
    rAbsDev := 0.0 - rAbsDev;
END_IF;
IF rAbsDev > rTolNm THEN
    nLevel := 2;
ELSIF rAbsDev > rTolNm * DL_NEAR THEN
    nLevel := 1;
END_IF;

FC_DL_GlassCoatingThicknessCalc := rThkNm;
END_FUNCTION
