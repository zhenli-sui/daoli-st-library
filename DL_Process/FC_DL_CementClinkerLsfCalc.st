(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementClinkerLsfCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥熟料（石灰饱和系数）
 * 功能 (Function)       : 石灰饱和系数 LSF 计算。LSF 回答的问题是"石灰够不够把硅酸都
 *                         饱和成 C3S"，是熟料强度潜力的第一控制指标。分母三项系数
 *                         (2.8/1.2/0.65) 来自各氧化物的饱和配碱量，不可随意改比例——
 *                         把 Al2O3 与 Fe2O3 系数对调会让 LSF 整体偏 2~4 个点，足以造成
 *                         配料误判。另须扣除游离石灰：f-CaO 是已"过期"的石灰，参与
 *                         LSF 计算会把系数虚高。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372 硅酸盐水泥熟料
 *                         与《水泥工艺学》石灰饱和系数定义式；f-CaO 扣除与分级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 各氧化物质量百分比 %；LSF 输出为百分数（0~200 量级）。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCaoPct   : REAL ｜ 熟料 CaO %
// [IN   ] rFcaoPct  : REAL ｜ 游离石灰 f-CaO %
// [IN   ] rSio2Pct  : REAL ｜ 熟料 SiO2 %
// [IN   ] rAl2o3Pct : REAL ｜ 熟料 Al2O3 %
// [IN   ] rFe2o3Pct : REAL ｜ 熟料 Fe2O3 %
// [OUT  ] rLsfPct   : REAL ｜ 石灰饱和系数 %
// [OUT  ] rCaoEff   : REAL ｜ 有效 CaO（扣除游离石灰） %
// [OUT  ] nLevel    : INT  ｜ 0 正常 1 边缘 2 越界
// [OUT  ] bBad      : BOOL ｜ 入参非法
// [RET  ] LSF       : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: LSF=(CaO−fCaO)/(2.8SiO2+1.2Al2O3+0.65Fe2O3)×100
// 调用示例 / usage:
//   rL := FC_DL_CementClinkerLsfCalc(rCaoPct := 65.8, rFcaoPct := 1.2, rSio2Pct := 21.9,
//           rAl2o3Pct := 5.4, rFe2o3Pct := 3.6, rLsfPct => rLs, rCaoEff => rCe,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批熟料化学分析结果录入后一次；在线 XRF 可 15 min 一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；硅酸盐水泥熟料口径，硫铝酸盐另配
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementClinkerLsfCalc : REAL
VAR_INPUT
    rCaoPct   : REAL;   // CaO [%] / Lime [%]
    rFcaoPct  : REAL;   // 游离石灰 [%] / Free lime [%]
    rSio2Pct  : REAL;   // SiO2 [%] / Silica [%]
    rAl2o3Pct : REAL;   // Al2O3 [%] / Alumina [%]
    rFe2o3Pct : REAL;   // Fe2O3 [%] / Iron oxide [%]
END_VAR
VAR_OUTPUT
    rLsfPct : REAL;   // 饱和系数 [%] / LSF [%]
    rCaoEff : REAL;   // 有效 CaO [%] / Effective lime [%]
    nLevel  : INT;    // 等级 / Level
    bBad    : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDenom : REAL;   // 分母饱和量 [%] / Saturation denominator [%]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_K_SIO2 : REAL := 2.800;    // SiO2 饱和系数 [-] / Silica coefficient
    DL_K_AL   : REAL := 1.200;    // Al2O3 饱和系数 [-] / Alumina coefficient
    DL_K_FE   : REAL := 0.650;    // Fe2O3 饱和系数 [-] / Iron coefficient
    DL_OK_LO  : REAL := 92.0;     // 常规下限 [%] / Typical lower bound
    DL_OK_HI  : REAL := 98.0;     // 常规上限 [%] / Typical upper bound
    DL_WARN_W : REAL := 4.0;      // 边缘带宽 [%] / Marginal band
END_VAR

// 段 1｜预置
FC_DL_CementClinkerLsfCalc := -1.0;
rLsfPct := 0.0;
rCaoEff := 0.0;
nLevel := 0;
bBad := FALSE;
rDenom := 0.0;

// 段 2｜非有限拦截
IF NOT (rCaoPct > -DL_BIG AND rCaoPct < DL_BIG)
   OR NOT (rFcaoPct > -DL_BIG AND rFcaoPct < DL_BIG)
   OR NOT (rSio2Pct > -DL_BIG AND rSio2Pct < DL_BIG)
   OR NOT (rAl2o3Pct > -DL_BIG AND rAl2o3Pct < DL_BIG)
   OR NOT (rFe2o3Pct > -DL_BIG AND rFe2o3Pct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：氧化物不得为负；游离石灰不得超过总 CaO
IF (rCaoPct < 0.0) OR (rFcaoPct < 0.0) OR (rSio2Pct < 0.0)
   OR (rAl2o3Pct < 0.0) OR (rFe2o3Pct < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rFcaoPct > rCaoPct THEN
    bBad := TRUE;   // 游离石灰多于总石灰，化验数据必错
    RETURN;
END_IF;

// 段 4｜饱和量分母：三项全为酸性氧化物，合计为 0 时 LSF 无定义
rDenom := DL_K_SIO2 * rSio2Pct + DL_K_AL * rAl2o3Pct + DL_K_FE * rFe2o3Pct;
IF rDenom <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜有效石灰与 LSF
rCaoEff := rCaoPct - rFcaoPct;
rLsfPct := rCaoEff / rDenom * 100.0;

// 段 6｜分级：常规窑 92~98，偏低强度不足，偏高 f-CaO 与窑皮风险
IF (rLsfPct >= DL_OK_LO) AND (rLsfPct <= DL_OK_HI) THEN
    nLevel := 0;
ELSIF (rLsfPct >= DL_OK_LO - DL_WARN_W) AND (rLsfPct <= DL_OK_HI + DL_WARN_W) THEN
    nLevel := 1;
ELSE
    nLevel := 2;
END_IF;

FC_DL_CementClinkerLsfCalc := rLsfPct;
END_FUNCTION
