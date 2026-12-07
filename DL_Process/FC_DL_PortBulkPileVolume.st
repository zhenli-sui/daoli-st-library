(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortBulkPileVolume
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   散货堆场料堆体积与吨位（长条梯形堆）。
 *     断面为梯形：顶宽 = 底宽 − 2·h·m（m 为水平/垂直坡比 = cot 休止角），
 *     断面积 = (底宽 + 顶宽)/2 × 高，体积 = 断面积 × 堆长。
 *     为什么不直接用三角形堆：堆场实际都是推平的长条堆，用锥体公式会低估 30~50%，
 *     盘库结果与账面差几十万吨的根源常在此。
 *     坡比用输入而不是三角函数：现场量的是"每升高 1 m 外扩几米"，比测休止角可靠。
 *     顶宽为负（坡比过大或堆太高）判几何不可行，不输出可疑吨位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 尺寸 m、坡比 0.5..3.0（水平/垂直）、密度 t/m³；输出 m³ 与 t
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBaseWidthM    : REAL                   ｜ 堆底宽 m
// [IN  ] fPileHeightM   : REAL                   ｜ 堆高 m
// [IN  ] fSlopeRatio    : REAL                   ｜ 水平/垂直坡比
// [IN  ] fLengthM       : REAL                   ｜ 堆长 m
// [IN  ] fBulkDensity   : REAL                   ｜ 堆积密度 t/m³
// [OUT ] fTopWidthM     : REAL                   ｜ 堆顶宽 m
// [OUT ] fVolumeM3      : REAL                   ｜ 堆体积 m³
// [OUT ] fTons          : REAL                   ｜ 堆存量 t
// [OUT ] bGeoFail       : BOOL                   ｜ 顶宽为负，几何不可行
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fArea          : REAL                   ｜ 断面积 m²
// 计算口径 / formula: top = base − 2·h·m ；A = (base+top)/2·h ；V = A·L ；t = V·ρ
// 调用示例 / usage:
//   bV := FC_DL_PortBulkPileVolume(fBaseWidthM := 40.0, fPileHeightM := 12.0,
//             fSlopeRatio := 1.5, fLengthM := 120.0, fBulkDensity := 1.6,
//             fTopWidthM => fW, fVolumeM3 => fV, fTons => fT, bGeoFail => bG, bOk => bOk);
//     // 顶宽 4 m；断面 264 m²；体积 31680 m³；约 5.07 万吨
// 扫描周期 / scan:  月度盘库或堆场容量规划；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortBulkPileVolume : BOOL
VAR_INPUT
    fBaseWidthM    : REAL                  ;  // 堆底宽 m / Base width in metres
    fPileHeightM   : REAL                  ;  // 堆高 m / Pile height in metres
    fSlopeRatio    : REAL                  ;  // 水平/垂直坡比 / Horizontal to vertical slope ratio
    fLengthM       : REAL                  ;  // 堆长 m / Pile length in metres
    fBulkDensity   : REAL                  ;  // 堆积密度 t/m³ / Bulk density in tonnes per cubic metre
END_VAR
VAR_OUTPUT
    fTopWidthM     : REAL                  ;  // 堆顶宽 m / Top width in metres
    fVolumeM3      : REAL                  ;  // 堆体积 m³ / Pile volume in cubic metres
    fTons          : REAL                  ;  // 堆存量 t / Stockpile tonnage
    bGeoFail       : BOOL                  ;  // 顶宽为负，几何不可行 / Negative top width, geometry infeasible
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fArea          : REAL                  ;  // 断面积 m² / Cross-section area in square metres
END_VAR
VAR CONSTANT
    DL_PILE_MIN_W        : REAL       := 0.0           ;  // 顶宽下限 m / Top width floor in metres
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortBulkPileVolume := FALSE;
bOk := FALSE; bGeoFail := FALSE;
fTopWidthM := 0.0; fVolumeM3 := 0.0; fTons := 0.0;
fArea := 0.0;

(* 段 1：全域闸 *)
IF (fBaseWidthM < 2.0) OR (fBaseWidthM > 300.0) THEN RETURN; END_IF;    // 底宽越界 / Base width out of range
IF (fPileHeightM < 0.5) OR (fPileHeightM > 60.0) THEN RETURN; END_IF;   // 堆高越界 / Height out of range
IF (fSlopeRatio < 0.5) OR (fSlopeRatio > 3.0) THEN RETURN; END_IF;      // 坡比越界 / Slope ratio out of range
IF (fLengthM < 1.0) OR (fLengthM > 2000.0) THEN RETURN; END_IF;         // 堆长越界 / Length out of range
IF (fBulkDensity <= 0.0) OR (fBulkDensity > 6.0) THEN RETURN; END_IF;   // 密度越界 / Density out of range

(* 段 2：几何可行性与体积 *)
fTopWidthM := fBaseWidthM - 2.0 * fPileHeightM * fSlopeRatio;           // 顶宽 / Top width
IF fTopWidthM < DL_PILE_MIN_W THEN
    bGeoFail := TRUE;                                                   // 顶宽为负，堆不成 / Infeasible pile
    FC_DL_PortBulkPileVolume := FALSE;
    RETURN;
END_IF;
fArea := (fBaseWidthM + fTopWidthM) / 2.0 * fPileHeightM;              // 断面积 / Cross-section area
fVolumeM3 := fArea * fLengthM;                                          // 体积 / Volume
fTons := fVolumeM3 * fBulkDensity;                                      // 吨位 / Tonnage
bOk := TRUE;
FC_DL_PortBulkPileVolume := bOk;

END_FUNCTION
