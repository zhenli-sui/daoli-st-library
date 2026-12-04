(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioKlaEstimate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（细胞培养）
 * 功能 (Function)       :
 *   用 Van't Riet 经验关联式估算体积传质系数：
 *   kLa = C × (P/V)^a × vs^b（SI 单位下）
 *   其中 P/V 为单位体积通气功率 W/m³、vs 为表观气速 m/s、C/a/b 随培养基聚并性取两组：
 *   聚并型（清水、盐溶液）C=0.026、a=0.4、b=0.5（kLa 输出 1/s）；
 *   非聚并型（含蛋白/表面活性剂的培养基）C=0.002、a=0.7、b=0.2。
 *   ① **两组常数不可混用**：细胞培养基属非聚并体系，用清水常数会把 kLa 高估一个
 *      数量级，进而把通气量设计成只有实际的 1/5；
 *   ② 关联式本身是拟合结果，误差带约 ±30%，本件输出 kLa 同时输出 bExtrapolated，
 *      当 P/V 或 vs 落在经验区间外（P/V>2e4、vs>0.1）时置位，提示必须用实测校核；
 *   ③ 输出统一折成 1/h（×3600），与运行侧 kLa 的口径一致，避免两处单位打架。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Van't Riet K. (1979)
 *                         "Review of measuring methods and results in nonviscous
 *                         gas-liquid mass transfer"（Ind. Eng. Chem. Process Des. Dev.
 *                         18(3)）中的 kLa 关联式两组常数，量纲按 SI 复原
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；EXPT 运算
 * 接口约定 (Contract)   : rPowerPerVol >0；rSuperficialVel >0；nMedia ∈ {1,2}
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rPowerPerVol   : REAL ｜ 单位体积通气功率 P/V，W/m³（典型 500~5000）
// [IN ] rSuperficialVel: REAL ｜ 表观气速 vs，m/s（典型 0.002~0.05）
// [IN ] nMedia         : INT  ｜ 1=聚并型 2=非聚并型（培养基一律选 2）
// [OUT] rKlaPerHour    : REAL ｜ 估算 kLa，1/h
// [OUT] rKlaPerSec     : REAL ｜ 估算 kLa，1/s
// [OUT] bExtrapolated  : BOOL ｜ 超出经验区间（须实测校核）
// [OUT] bBad           : BOOL ｜ 入参非法
// [RET] 有效           : BOOL（= NOT bBad）
// 计算口径 / formula: kLa[1/s] = C*(P/V)^a*vs^b，再 ×3600 得 1/h
// 调用示例 / usage:
//   // 非聚并培养基：P/V=2000 W/m³、vs=0.01 m/s
//   bOk := FC_DL_PharmaBioKlaEstimate(rPowerPerVol := 2000.0, rSuperficialVel := 0.01,
//            nMedia := 2, rKlaPerHour => rK, rKlaPerSec => rS,
//            bExtrapolated => bE, bBad => bB);
//   // kLa[1/s]=0.002*2000^0.7*0.01^0.2≈0.163 → rK≈586 1/h（经验式，须实测校核）
// 扫描周期 / scan:  设计核算/配方切换时调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioKlaEstimate : BOOL
VAR_INPUT
    rPowerPerVol    : REAL;
    rSuperficialVel : REAL;
    nMedia          : INT;
END_VAR
VAR_OUTPUT
    rKlaPerHour   : REAL;
    rKlaPerSec    : REAL;
    bExtrapolated : BOOL;
    bBad          : BOOL;
END_VAR
VAR
    rC : REAL;
    rA : REAL;
    rB : REAL;
    rPv : REAL;
    rVs : REAL;
END_VAR
VAR CONSTANT
    DL_SEC_PER_HOUR : REAL := 3600.0;
    DL_PV_HI        : REAL := 20000.0;   // 功率密度经验上界 W/m³
    DL_VS_HI        : REAL := 0.1;       // 表观气速经验上界 m/s
    DL_VS_LO        : REAL := 0.0005;    // 表观气速经验下界 m/s
END_VAR

FC_DL_PharmaBioKlaEstimate := FALSE;
rKlaPerHour := 0.0; rKlaPerSec := 0.0; bExtrapolated := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF rPowerPerVol <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rSuperficialVel <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜按聚并性选常数（培养基必须用非聚并组）
IF nMedia = 1 THEN
    rC := 0.026; rA := 0.4; rB := 0.5;
ELSIF nMedia = 2 THEN
    rC := 0.002; rA := 0.7; rB := 0.2;
ELSE
    bBad := TRUE; RETURN;
END_IF;

// 段 3｜量纲保护区：先把入参夹到经验区间的**边界内**再取幂，
//       避免极端值在 EXPT 上产生 Inf/0 污染下游（夹紧只用于计算，bExtrapolated 如实上报）
rPv := rPowerPerVol;
rVs := rSuperficialVel;
IF rPv > DL_PV_HI THEN
    bExtrapolated := TRUE;
    rPv := DL_PV_HI;
END_IF;
IF rVs > DL_VS_HI THEN
    bExtrapolated := TRUE;
    rVs := DL_VS_HI;
END_IF;
IF rVs < DL_VS_LO THEN
    bExtrapolated := TRUE;
    rVs := DL_VS_LO;
END_IF;

// 段 4｜关联式
rKlaPerSec := rC * EXPT(rPv, rA) * EXPT(rVs, rB);
rKlaPerHour := rKlaPerSec * DL_SEC_PER_HOUR;

FC_DL_PharmaBioKlaEstimate := TRUE;
END_FUNCTION
