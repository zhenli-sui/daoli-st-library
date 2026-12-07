(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioReactorOtrCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（细胞培养）
 * 功能 (Function)       :
 *   生物反应器氧传递与耗氧核算：
 *   OTR = kLa × (C* − C)，单位 mmol/(L·h)；
 *   比耗氧速率 OUR = OTR / 活细胞密度，单位 pmol/(cell·h)。
 *   ① 单位链是本件的核心：kLa 用 1/h、浓度用 mmol/L，则 OTR 直接是 mmol/(L·h)；
 *      再把 mmol/L 折成 mol/L 是 ×1e−3、密度 1e6 cells/mL 折成 cells/L 是 ×1e9，
 *      两相抵后 **pmol/(cell·h) 在数值上等于 OTR ÷ 密度**，不需要再乘任何系数；
 *      多乘或少乘 1000 会把正常 5~15 pmol/(cell·h) 算成 5000，一眼假但极难反查；
 *   ② 饱和度为 C/C*，用它判断是否已进入"氧限制"（<30% 时 kLa 再大也提不上去，
 *      该加富氧或提高罐压，而不是继续加转速）；
 *   ③ C 大于 C* 时 OTR 为负（过饱和解吸），本件保留负值并置 bSupersat，
 *      不夹到 0——夹零会把"溶解氧探头标定偏高"这个真实故障抹掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生物反应工程原理》（化学工业
 *                         出版社）第 5 章气液传质、第 6 章细胞耗氧动力学；
 *                         单位换算按 SI 与 GB 3102 量纲一致性核查
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : rDensity 为 0 时不计算比耗氧（输出 0 并置 bNoDensity）
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rKla     : REAL ｜ 体积传质系数 kLa，1/h（典型 50~300）
// [IN ] rCstar   : REAL ｜ 饱和溶氧浓度 C*，mmol/L（37℃ 水中约 0.2）
// [IN ] rC       : REAL ｜ 实测溶氧浓度 C，mmol/L
// [IN ] rDensity : REAL ｜ 活细胞密度，1e6 cells/mL（0 表示不计比耗氧）
// [OUT] rOtr     : REAL ｜ 氧传递速率，mmol/(L·h)（可为负）
// [OUT] rOurCell : REAL ｜ 比耗氧速率，pmol/(cell·h)
// [OUT] rSatPct  : REAL ｜ 溶氧饱和度 C/C*，%
// [OUT] bLimit   : BOOL ｜ 饱和度 <30%（氧限制区）
// [OUT] bSupersat: BOOL ｜ C > C*（过饱和，先查探头标定）
// [OUT] bNoDensity: BOOL ｜ 密度为 0，未算比耗氧
// [OUT] bBad     : BOOL ｜ 入参非法（kLa<0 或 C*≤0）
// [RET] 有效     : BOOL（= NOT bBad）
// 计算口径 / formula: OTR=kLa*(C*-C)；OUR=OTR/density；sat=100*C/C*
// 调用示例 / usage:
//   // kLa=120/h、C*=0.20、C=0.06 mmol/L、密度 8（即 8e6 cells/mL）
//   bOk := FC_DL_PharmaBioReactorOtrCalc(rKla := 120.0, rCstar := 0.20, rC := 0.06,
//            rDensity := 8.0, rOtr => rO, rOurCell => rU, rSatPct => rS,
//            bLimit => bL, bSupersat => bS2, bNoDensity => bN, bBad => bB);
//   // rO=16.8 mmol/(L·h)、rU=2.1 pmol/(cell·h)、rS=30.0%、bL=FALSE(恰 30)
// 扫描周期 / scan:  每个控制周期算一次（通常 1 s）；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioReactorOtrCalc : BOOL
VAR_INPUT
    rKla     : REAL;
    rCstar   : REAL;
    rC       : REAL;
    rDensity : REAL;
END_VAR
VAR_OUTPUT
    rOtr      : REAL;
    rOurCell  : REAL;
    rSatPct   : REAL;
    bLimit    : BOOL;
    bSupersat : BOOL;
    bNoDensity: BOOL;
    bBad      : BOOL;
END_VAR

FC_DL_PharmaBioReactorOtrCalc := FALSE;
rOtr := 0.0; rOurCell := 0.0; rSatPct := 0.0;
bLimit := FALSE; bSupersat := FALSE; bNoDensity := FALSE; bBad := FALSE;

// 段 1｜入参校验：C* 是除数，必须为正
IF rKla < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rCstar <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rDensity < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜传质推动力与 OTR（保留负值：过饱和是真实的解吸过程）
rOtr := rKla * (rCstar - rC);

// 段 3｜饱和度
rSatPct := rC / rCstar * 100.0;
IF rSatPct < 30.0 THEN
    bLimit := TRUE;
END_IF;
IF rC > rCstar THEN
    bSupersat := TRUE;
END_IF;

// 段 4｜比耗氧（单位链已在头注说明：数值上 OTR ÷ 密度）
IF rDensity <= 0.0 THEN
    bNoDensity := TRUE;
    rOurCell := 0.0;
ELSE
    rOurCell := rOtr / rDensity;
END_IF;

FC_DL_PharmaBioReactorOtrCalc := TRUE;
END_FUNCTION
