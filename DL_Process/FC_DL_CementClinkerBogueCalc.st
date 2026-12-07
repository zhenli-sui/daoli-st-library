(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementClinkerBogueCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥熟料（矿物组成）
 * 功能 (Function)       : Bogue 法计算熟料四大矿物（C3S/C2S/C3A/C4AF）。四式为联立解：
 *                         C3S 先由全分析算出，C2S 再由"硅总量减去已进 C3S 的硅"得到——
 *                         顺序不可颠倒，先算 C2S 会得到错值而不报错。C3A 与 C4AF 由铝铁
 *                         分配决定：铁先占满形成 C4AF（3.043 倍），剩余铝才成 C3A。因此
 *                         铁高则 C3A 低，这也是"高铁配料耐 sulfate"的由来。
 *                         任何一项算出负值都说明全分析数据越界，本件钳零并置标志，
 *                         绝不把负数直接输出（负数矿物在报表上会被误读成"缺项"）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Bogue 矿物组成计算式
 *                         （《水泥工艺学》第三章）与 GB/T 176 水泥化学分析方法；
 *                         负值钳制与合计闭合校验为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 输入各氧化物 %，输出矿物 % 与合计 %。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCaoPct   : REAL ｜ CaO %
// [IN   ] rFcaoPct  : REAL ｜ 游离石灰 %
// [IN   ] rSio2Pct  : REAL ｜ SiO2 %
// [IN   ] rAl2o3Pct : REAL ｜ Al2O3 %
// [IN   ] rFe2o3Pct : REAL ｜ Fe2O3 %
// [IN   ] rSo3Pct   : REAL ｜ SO3 %
// [OUT  ] rC3sPct   : REAL ｜ 硅酸三钙 %
// [OUT  ] rC2sPct   : REAL ｜ 硅酸二钙 %
// [OUT  ] rC3aPct   : REAL ｜ 铝酸三钙 %
// [OUT  ] rC4afPct  : REAL ｜ 铁铝酸四钙 %
// [OUT  ] rSumPct   : REAL ｜ 四矿物合计 %
// [OUT  ] bNeg      : BOOL ｜ 出现负值（数据越界）
// [OUT  ] nLevel    : INT   ｜ 0 正常 1 合计临界 2 合计异常
// [OUT  ] bBad      : BOOL  ｜ 入参非法
// [RET  ] C3S       : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula:
//   C3S=4.071(CaO−fCaO)−7.600SiO2−6.718Al2O3−1.430Fe2O3−2.852SO3
//   C2S=2.867SiO2−0.7544C3S；C3A=2.650Al2O3−1.692Fe2O3；C4AF=3.043Fe2O3
// 调用示例 / usage:
//   rS := FC_DL_CementClinkerBogueCalc(rCaoPct := 65.8, rFcaoPct := 1.2, rSio2Pct := 21.9,
//           rAl2o3Pct := 5.4, rFe2o3Pct := 3.6, rSo3Pct := 0.6,
//           rC3sPct => rS3, rC2sPct => rS2, rC3aPct => rA3, rC4afPct => rA4,
//           rSumPct => rSm, bNeg => bNg, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批熟料全分析后一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；Bogue 法为经验式，含微量组分时与 XRD 有偏差
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementClinkerBogueCalc : REAL
VAR_INPUT
    rCaoPct   : REAL;   // CaO [%] / Lime [%]
    rFcaoPct  : REAL;   // 游离石灰 [%] / Free lime [%]
    rSio2Pct  : REAL;   // SiO2 [%] / Silica [%]
    rAl2o3Pct : REAL;   // Al2O3 [%] / Alumina [%]
    rFe2o3Pct : REAL;   // Fe2O3 [%] / Iron oxide [%]
    rSo3Pct   : REAL;   // SO3 [%] / Sulfate [%]
END_VAR
VAR_OUTPUT
    rC3sPct  : REAL;   // C3S [%] / Alite [%]
    rC2sPct  : REAL;   // C2S [%] / Belite [%]
    rC3aPct  : REAL;   // C3A [%] / Aluminate [%]
    rC4afPct : REAL;   // C4AF [%] / Ferrite [%]
    rSumPct  : REAL;   // 合计 [%] / Sum [%]
    bNeg     : BOOL;   // 负值标志 / Negative flag
    nLevel   : INT;    // 等级 / Level
    bBad     : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rCaoEff : REAL;   // 有效 CaO [%] / Effective lime [%]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_K_C3S_C: REAL := 4.071;    // C3S 石灰系数 [-] / C3S lime factor
    DL_K_C3S_S: REAL := 7.600;    // C3S 硅系数 [-] / C3S silica factor
    DL_K_C3S_A: REAL := 6.718;    // C3S 铝系数 [-] / C3S alumina factor
    DL_K_C3S_F: REAL := 1.430;    // C3S 铁系数 [-] / C3S iron factor
    DL_K_C3S_T: REAL := 2.852;    // C3S 硫系数 [-] / C3S sulfate factor
    DL_K_C2S_S: REAL := 2.867;    // C2S 硅系数 [-] / C2S silica factor
    DL_K_C2S_3: REAL := 0.7544;   // C2S 扣 C3S 系数 [-] / C2S alite deduction
    DL_K_C3A_A: REAL := 2.650;    // C3A 铝系数 [-] / C3A alumina factor
    DL_K_C3A_F: REAL := 1.692;    // C3A 扣铁系数 [-] / C3A iron deduction
    DL_K_C4AF : REAL := 3.043;    // C4AF 铁系数 [-] / C4AF iron factor
    DL_SUM_LO : REAL := 92.0;     // 合计下限 [%] / Sum lower bound
    DL_SUM_HI : REAL := 104.0;    // 合计上限 [%] / Sum upper bound
END_VAR

// 段 1｜预置
FC_DL_CementClinkerBogueCalc := -1.0;
rC3sPct := 0.0;
rC2sPct := 0.0;
rC3aPct := 0.0;
rC4afPct := 0.0;
rSumPct := 0.0;
bNeg := FALSE;
nLevel := 0;
bBad := FALSE;
rCaoEff := 0.0;

// 段 2｜非有限拦截
IF NOT (rCaoPct > -DL_BIG AND rCaoPct < DL_BIG)
   OR NOT (rFcaoPct > -DL_BIG AND rFcaoPct < DL_BIG)
   OR NOT (rSio2Pct > -DL_BIG AND rSio2Pct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rAl2o3Pct > -DL_BIG AND rAl2o3Pct < DL_BIG)
   OR NOT (rFe2o3Pct > -DL_BIG AND rFe2o3Pct < DL_BIG)
   OR NOT (rSo3Pct > -DL_BIG AND rSo3Pct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：全分析各组分不得为负；游离石灰不得超总石灰
IF (rCaoPct < 0.0) OR (rFcaoPct < 0.0) OR (rSio2Pct < 0.0)
   OR (rAl2o3Pct < 0.0) OR (rFe2o3Pct < 0.0) OR (rSo3Pct < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rFcaoPct > rCaoPct THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜C3S 先算（其余矿物都依赖它，顺序不可换）
rCaoEff := rCaoPct - rFcaoPct;
rC3sPct := DL_K_C3S_C * rCaoEff - DL_K_C3S_S * rSio2Pct
           - DL_K_C3S_A * rAl2o3Pct - DL_K_C3S_F * rFe2o3Pct
           - DL_K_C3S_T * rSo3Pct;
IF rC3sPct < 0.0 THEN
    rC3sPct := 0.0;
    bNeg := TRUE;   // 石灰严重不足，Bogue 假设失效
END_IF;

// 段 5｜C2S：硅总量扣掉已进 C3S 的部分
rC2sPct := DL_K_C2S_S * rSio2Pct - DL_K_C2S_3 * rC3sPct;
IF rC2sPct < 0.0 THEN
    rC2sPct := 0.0;
    bNeg := TRUE;
END_IF;

// 段 6｜C3A 与 C4AF：铁优先占满成 C4AF，剩余铝成 C3A
rC4afPct := DL_K_C4AF * rFe2o3Pct;
rC3aPct := DL_K_C3A_A * rAl2o3Pct - DL_K_C3A_F * rFe2o3Pct;
IF rC3aPct < 0.0 THEN
    rC3aPct := 0.0;   // 铝不足，铁全部进 C4AF 后无剩余
    bNeg := TRUE;
END_IF;

// 段 7｜合计闭合校验：四矿物之和应接近 100，明显不足说明漏项或数据错
rSumPct := rC3sPct + rC2sPct + rC3aPct + rC4afPct;
IF (rSumPct < DL_SUM_LO) OR (rSumPct > DL_SUM_HI) THEN
    nLevel := 2;
ELSIF (rSumPct < DL_SUM_LO + 3.0) OR (rSumPct > DL_SUM_HI - 3.0) THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;
IF bNeg THEN
    nLevel := 2;   // 出现钳零即视为数据越界，等级不得低于 2
END_IF;

FC_DL_CementClinkerBogueCalc := rC3sPct;
END_FUNCTION
