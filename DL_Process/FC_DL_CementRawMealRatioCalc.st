(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementRawMealRatioCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥生料（双组分配料）
 * 功能 (Function)       : 双组分生料配比正解（石灰石＋黏土），以钙硅比为目标。
 *                         现场最常见的错误是按"CaO 目标 44%"直接加权平均，那求出的是
 *                         CaO 含量达标而非率值达标——同一 CaO 下 SiO2 变了，率值就崩了。
 *                         故本件以 CaO/SiO2 比值（率值口径）为目标反解石灰石比例，
 *                         并回代验证实际率值，防止"比例算出界（<0 或 >1）还在用"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《水泥工艺学》生料配料章
 *                         （双组分量守恒解、率值控制）与 GB/T 176 化学分析；
 *                         率值反解与回代校验为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 各组分含量 %，目标率值无量纲；输出比例 %。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCaoLs      : REAL ｜ 石灰石 CaO %
// [IN   ] rSio2Ls     : REAL ｜ 石灰石 SiO2 %
// [IN   ] rCaoClay    : REAL ｜ 黏土 CaO %
// [IN   ] rSio2Clay   : REAL ｜ 黏土 SiO2 %
// [IN   ] rTargetRatio: REAL ｜ 目标 CaO/SiO2 比值（典型 2.6~3.2）
// [OUT  ] rLsPct      : REAL ｜ 石灰石配比 %
// [OUT  ] rClayPct    : REAL ｜ 黏土配比 %
// [OUT  ] rRatioAct   : REAL ｜ 回代实际率值
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 配比极端 2 无解或越界
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 石灰石配比  : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: x=[R·SiO2黏−CaO黏] / [(CaO石−CaO黏) − R·(SiO2石−SiO2黏)]
// 调用示例 / usage:
//   rX := FC_DL_CementRawMealRatioCalc(rCaoLs := 52.0, rSio2Ls := 3.5,
//           rCaoClay := 4.0, rSio2Clay := 62.0, rTargetRatio := 2.90,
//           rLsPct => rL, rClayPct => rC, rRatioAct => rRa,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批原料分析后重算一次配比）
// 运行环境 / env:   IEC 61131-3 标准 ST；仅两组分，含铁粉/砂岩三组分须用三组分解
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementRawMealRatioCalc : REAL
VAR_INPUT
    rCaoLs       : REAL;   // 石灰石 CaO [%] / Limestone CaO [%]
    rSio2Ls      : REAL;   // 石灰石 SiO2 [%] / Limestone silica [%]
    rCaoClay     : REAL;   // 黏土 CaO [%] / Clay CaO [%]
    rSio2Clay    : REAL;   // 黏土 SiO2 [%] / Clay silica [%]
    rTargetRatio : REAL;   // 目标率值 [-] / Target ratio [-]
END_VAR
VAR_OUTPUT
    rLsPct    : REAL;   // 石灰石配比 [%] / Limestone share [%]
    rClayPct  : REAL;   // 黏土配比 [%] / Clay share [%]
    rRatioAct : REAL;   // 实际率值 [-] / Actual ratio [-]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDenom : REAL;   // 分母 [-] / Denominator [-]
    rNum   : REAL;   // 分子 [-] / Numerator [-]
    rX     : REAL;   // 石灰石分率 [-] / Limestone fraction [-]
    rCaoMx : REAL;   // 混合 CaO [%] / Mixed CaO [%]
    rSiMx  : REAL;   // 混合 SiO2 [%] / Mixed silica [%]
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS  : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_EDGE : REAL := 0.02;     // 配比边缘带宽 [-] / Edge band on fraction
END_VAR

// 段 1｜预置
FC_DL_CementRawMealRatioCalc := -1.0;
rLsPct := 0.0;
rClayPct := 0.0;
rRatioAct := 0.0;
nLevel := 0;
bBad := FALSE;
rDenom := 0.0;
rNum := 0.0;
rX := 0.0;
rCaoMx := 0.0;
rSiMx := 0.0;

// 段 2｜非有限拦截
IF NOT (rCaoLs > -DL_BIG AND rCaoLs < DL_BIG)
   OR NOT (rSio2Ls > -DL_BIG AND rSio2Ls < DL_BIG)
   OR NOT (rCaoClay > -DL_BIG AND rCaoClay < DL_BIG)
   OR NOT (rSio2Clay > -DL_BIG AND rSio2Clay < DL_BIG)
   OR NOT (rTargetRatio > -DL_BIG AND rTargetRatio < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：含量非负；目标率值须为正（负率值无物理意义）
IF (rCaoLs < 0.0) OR (rSio2Ls < 0.0) OR (rCaoClay < 0.0) OR (rSio2Clay < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTargetRatio <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜解双组分方程（分母为 0 表示两种料在率值上无区分度，无法调配）
rNum := rTargetRatio * rSio2Clay - rCaoClay;
rDenom := (rCaoLs - rCaoClay) - rTargetRatio * (rSio2Ls - rSio2Clay);
IF rDenom > -DL_EPS AND rDenom < DL_EPS THEN
    bBad := TRUE;   // 两料率值相同，任何配比都得到同一率值，方程组退化
    RETURN;
END_IF;
rX := rNum / rDenom;

// 段 5｜越界判定：分率必须落在 (0,1)
IF (rX <= 0.0) OR (rX >= 1.0) THEN
    rLsPct := 0.0;
    rClayPct := 0.0;
    nLevel := 2;    // 目标率值超出两原料可调范围，须换料或加第三组分
    FC_DL_CementRawMealRatioCalc := rX * 100.0;   // 仍返回带符号值供诊断
    RETURN;
END_IF;

// 段 6｜回代验证
rCaoMx := rX * rCaoLs + (1.0 - rX) * rCaoClay;
rSiMx := rX * rSio2Ls + (1.0 - rX) * rSio2Clay;
IF rSiMx <= DL_EPS THEN
    bBad := TRUE;   // 混合料无硅，率值无定义
    RETURN;
END_IF;
rRatioAct := rCaoMx / rSiMx;

// 段 7｜输出与分级
rLsPct := rX * 100.0;
rClayPct := 100.0 - rLsPct;
IF (rX < DL_EDGE) OR (rX > 1.0 - DL_EDGE) THEN
    nLevel := 1;   // 一种料几乎不用，工艺上难以稳定（喂料精度不够）
ELSE
    nLevel := 0;
END_IF;

FC_DL_CementRawMealRatioCalc := rLsPct;
END_FUNCTION
