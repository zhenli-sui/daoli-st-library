(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumJellyRollWrinkleIndex
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   卷芯起皱风险指数（卷绕张力 vs 临界屈曲应力）：
 *      单位张力 σ_t = T/w；临界应力 σ_cr = E·t/(2R)；指数 = σ_t/(σ_cr·t) 归一后比较。
 *      为什么看这个比值：起皱不是张力大小本身，而是"单位张力是否超过该卷径下极片的屈曲上限"，
 *      同一张力在小卷径安全、在大卷径起皱，只看张力设定值必然漏判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 张力 N、幅宽 mm、极片厚度 µm、卷径 mm、弹性模量 MPa
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTensionN      : REAL                       ｜ 卷绕张力 N
// [IN  ] fWebWidthMm    : REAL                       ｜ 极片幅宽 mm
// [IN  ] fThickUm       : REAL                       ｜ 极片厚度 µm
// [IN  ] fRollDiaMm     : REAL                       ｜ 当前卷径 mm
// [IN  ] fModulusMpa    : REAL                       ｜ 极片弹性模量 MPa
// [OUT ] fUnitTension   : REAL                       ｜ 单位张力 N/mm
// [OUT ] fCritStress    : REAL                       ｜ 临界屈曲应力 N/mm²
// [OUT ] fWrinkleIdx    : REAL                       ｜ 起皱风险指数（无量纲）
// [OUT ] bRisk          : BOOL                       ｜ 指数 > 0.8
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fThickMm       : REAL                       ｜ 厚度 mm
// [LOC ] fRadiusMm      : REAL                       ｜ 卷半径 mm
// [LOC ] fCapacity      : REAL                       ｜ 单位宽度承载 N/mm
// 计算口径 / formula: σ_t=T/w；σ_cr=E·t_mm/(2R)；idx=σ_t/(σ_cr·t_mm)
// 调用示例 / usage:
//   bV := FC_DL_LithiumJellyRollWrinkleIndex(fTensionN := 200.0, fWebWidthMm := 800.0,
//                 fThickUm := 150.0, fRollDiaMm := 1000.0, fModulusMpa := 210000.0,
//                 fUnitTension => fUt, fCritStress => fSc, fWrinkleIdx => fI, bRisk => bR, bOk => bOk);
//         // 0.25 N/mm；σ_cr=31.5 N/mm²；指数 0.053（安全）
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumJellyRollWrinkleIndex : BOOL
VAR_INPUT
    fTensionN      : REAL                      ;  // 卷绕张力 N / Winding tension
    fWebWidthMm    : REAL                      ;  // 极片幅宽 mm / Web width
    fThickUm       : REAL                      ;  // 极片厚度 µm / Electrode thickness
    fRollDiaMm     : REAL                      ;  // 当前卷径 mm / Current roll diameter
    fModulusMpa    : REAL                      ;  // 极片弹性模量 MPa / Electrode modulus
END_VAR
VAR_OUTPUT
    fUnitTension   : REAL                      ;  // 单位张力 N/mm / Tension per unit width
    fCritStress    : REAL                      ;  // 临界屈曲应力 N/mm² / Critical buckling stress
    fWrinkleIdx    : REAL                      ;  // 起皱风险指数（无量纲） / Wrinkle risk index
    bRisk          : BOOL                      ;  // 指数 > 0.8 / Wrinkle risk flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fThickMm       : REAL                      ;  // 厚度 mm / Thickness in millimetres
    fRadiusMm      : REAL                      ;  // 卷半径 mm / Roll radius
    fCapacity      : REAL                      ;  // 单位宽度承载 N/mm / Load capacity per width
END_VAR
VAR CONSTANT
    DL_WR_LIMIT          : REAL       := 0.8           ;  // 起皱指数阈值 / Wrinkle index limit
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumJellyRollWrinkleIndex := FALSE;
bOk := FALSE; bRisk := FALSE;
fUnitTension := 0.0; fCritStress := 0.0; fWrinkleIdx := 0.0;

(* 段 1：全域闸 *)
IF (fTensionN < 10.0) OR (fTensionN > 3000.0) THEN RETURN; END_IF;      // 张力越界 / Tension out of range
IF (fWebWidthMm < 50.0) OR (fWebWidthMm > 1600.0) THEN RETURN; END_IF;  // 幅宽越界 / Width out of range
IF (fThickUm < 30.0) OR (fThickUm > 400.0) THEN RETURN; END_IF;         // 厚度越界 / Thickness out of range
IF (fRollDiaMm < 60.0) OR (fRollDiaMm > 1800.0) THEN RETURN; END_IF;    // 卷径越界 / Diameter out of range
IF (fModulusMpa < 1000.0) OR (fModulusMpa > 300000.0) THEN RETURN; END_IF; // 模量越界 / Modulus out of range

(* 段 2：单位张力与临界应力 *)
fThickMm := fThickUm / 1000.0;
fRadiusMm := fRollDiaMm / 2.0;
fUnitTension := fTensionN / fWebWidthMm;
fCritStress := fModulusMpa * fThickMm / (2.0 * fRadiusMm);
fCapacity := fCritStress * fThickMm;                                    // N/mm / Load per width
IF fCapacity <= 0.000001 THEN RETURN; END_IF;                          // 防除零 / Division guard
fWrinkleIdx := fUnitTension / fCapacity;

bRisk := fWrinkleIdx > DL_WR_LIMIT;
bOk := TRUE;
FC_DL_LithiumJellyRollWrinkleIndex := bOk;

END_FUNCTION
