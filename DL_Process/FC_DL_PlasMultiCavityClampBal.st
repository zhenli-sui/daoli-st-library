(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasMultiCavityClampBal
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   多腔模的锁模力合计与腔位偏心校验。
 *     锁模力 = Σ(腔投影面积 × 型腔平均压力) × 0.1 bar→N/cm² 换算 /1000 → kN。
 *     偏心量：腔位按行优先填充，腔数少于格位数时质心偏离模板中心，
 *     偏心会让导柱单侧受载、产品飞边不对称。偏心超模板允许值直接判不可用。
 *     本件只算静态几何偏心，不做模板刚度变形分析。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 面积 cm²、压力 bar、节距 mm；腔数不得超过格位总数
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCavAreaCm2    : REAL                   ｜ 单腔投影面积 cm²
// [IN  ] nCav           : INT                    ｜ 实际腔数
// [IN  ] nCols          : INT                    ｜ 格位列数
// [IN  ] nRows          : INT                    ｜ 格位行数
// [IN  ] fCavPressBar   : REAL                   ｜ 型腔平均压力 bar
// [IN  ] fPitchX        : REAL                   ｜ 列节距 mm
// [IN  ] fPitchY        : REAL                   ｜ 行节距 mm
// [IN  ] fEccLimitMm    : REAL                   ｜ 模板允许偏心 mm
// [OUT ] fClampKN       : REAL                   ｜ 所需锁模力 kN
// [OUT ] fEccMm         : REAL                   ｜ 质心偏心量 mm
// [OUT ] bEccOver       : BOOL                   ｜ 偏心超允许值
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fSumX          : REAL                   ｜ 质心 X 累计/均值
// [LOC ] fSumY          : REAL                   ｜ 质心 Y 累计/均值
// [LOC ] nSlots         : INT                    ｜ 格位总数
// [LOC ] nIdx           : INT                    ｜ 腔位线性下标
// [LOC ] nCol           : INT                    ｜ 列号
// [LOC ] nRow           : INT                    ｜ 行号
// 计算口径 / formula: F = area×press×10×cav/1000 ；ecc = |Σpos/n − 中心|
// 调用示例 / usage:
//   bV := FC_DL_PlasMultiCavityClampBal(fCavAreaCm2 := 45.0, nCav := 4, nCols := 2, nRows := 2,
//             fCavPressBar := 500.0, fPitchX := 120.0, fPitchY := 140.0, fEccLimitMm := 30.0,
//             fClampKN => fF, fEccMm => fE, bEccOver => bE, bOk => bOk);
//     // 4 腔对称：F = 900 kN、偏心 0
// 扫描周期 / scan:  模具上机前一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasMultiCavityClampBal : BOOL
VAR_INPUT
    fCavAreaCm2    : REAL                  ;  // 单腔投影面积 cm² / Projected area per cavity in square centimetres
    nCav           : INT                   ;  // 实际腔数 / Actual cavity count
    nCols          : INT                   ;  // 格位列数 / Slot columns
    nRows          : INT                   ;  // 格位行数 / Slot rows
    fCavPressBar   : REAL                  ;  // 型腔平均压力 bar / Average cavity pressure in bar
    fPitchX        : REAL                  ;  // 列节距 mm / Column pitch in millimetres
    fPitchY        : REAL                  ;  // 行节距 mm / Row pitch in millimetres
    fEccLimitMm    : REAL                  ;  // 模板允许偏心 mm / Allowed eccentricity in millimetres
END_VAR
VAR_OUTPUT
    fClampKN       : REAL                  ;  // 所需锁模力 kN / Required clamping force in kilonewtons
    fEccMm         : REAL                  ;  // 质心偏心量 mm / Centroid eccentricity in millimetres
    bEccOver       : BOOL                  ;  // 偏心超允许值 / Eccentricity above the limit
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fSumX          : REAL                  ;  // 质心 X 累计/均值 / Centroid X accumulator then mean
    fSumY          : REAL                  ;  // 质心 Y 累计/均值 / Centroid Y accumulator then mean
    nSlots         : INT                   ;  // 格位总数 / Slot total
    nIdx           : INT                   ;  // 腔位线性下标 / Linear slot index
    nCol           : INT                   ;  // 列号 / Column index
    nRow           : INT                   ;  // 行号 / Row index
END_VAR
VAR CONSTANT
    DL_BAR_N_CM2         : REAL       := 10.0          ;  // 1 bar = 10 N/cm² / One bar equals ten newtons per square centimetre
    DL_N_TO_KN           : REAL       := 1000.0        ;  // N→kN / Newtons to kilonewtons
    DL_SLOT_MAX          : INT        := 256           ;  // 格位总数上限 / Slot count upper bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasMultiCavityClampBal := FALSE;
bOk := FALSE; bEccOver := FALSE;
fClampKN := 0.0; fEccMm := 0.0;
fSumX := 0.0; fSumY := 0.0;
nSlots := 0; nCol := 0; nRow := 0;

(* 段 1：全域闸 *)
IF (fCavAreaCm2 <= 0.0) OR (fCavAreaCm2 > 20000.0) THEN RETURN; END_IF;   // 面积越界 / Area out of range
IF (nCols < 1) OR (nCols > 32) THEN RETURN; END_IF;                      // 列数越界 / Columns out of range
IF (nRows < 1) OR (nRows > 32) THEN RETURN; END_IF;                      // 行数越界 / Rows out of range
nSlots := nCols * nRows;                                                 // 格位总数 / Slot total
IF nSlots > DL_SLOT_MAX THEN RETURN; END_IF;                             // 格位过多 / Too many slots
IF (nCav < 1) OR (nCav > nSlots) THEN RETURN; END_IF;                    // 腔数越界 / Cavity count out of range
IF (fCavPressBar < 100.0) OR (fCavPressBar > 2000.0) THEN RETURN; END_IF; // 型腔压力越界 / Cavity pressure out of range
IF (fPitchX <= 0.0) OR (fPitchX > 2000.0) THEN RETURN; END_IF;           // 列节距越界 / Column pitch out of range
IF (fPitchY <= 0.0) OR (fPitchY > 2000.0) THEN RETURN; END_IF;           // 行节距越界 / Row pitch out of range
IF (fEccLimitMm <= 0.0) OR (fEccLimitMm > 2000.0) THEN RETURN; END_IF;   // 允许偏心越界 / Limit out of range

(* 段 2：腔位质心（行优先填充，坐标以模板几何中心为原点） *)
FOR nIdx := 0 TO nSlots - 1 DO
    IF nIdx < nCav THEN
        nCol := nIdx MOD nCols;                                                   // 列号 / Column index
        nRow := nIdx / nCols;                                                     // 行号（整数除法）/ Row index, integer division
        fSumX := fSumX + (INT_TO_REAL(nCol) - (INT_TO_REAL(nCols) - 1.0) / 2.0) * fPitchX;  // 累计 X 矩 / Accumulate X moment
        fSumY := fSumY + (INT_TO_REAL(nRow) - (INT_TO_REAL(nRows) - 1.0) / 2.0) * fPitchY;  // 累计 Y 矩 / Accumulate Y moment
    END_IF;
END_FOR;

(* 段 3：锁模力与偏心（nCav≥1 恒成立，除数安全） *)
fClampKN := fCavAreaCm2 * fCavPressBar * DL_BAR_N_CM2 * INT_TO_REAL(nCav) / DL_N_TO_KN;
fSumX := fSumX / INT_TO_REAL(nCav);                       // 质心 X / Centroid X
fSumY := fSumY / INT_TO_REAL(nCav);                       // 质心 Y / Centroid Y
fEccMm := SQRT(fSumX * fSumX + fSumY * fSumY);            // 偏心量 / Eccentricity
bEccOver := fEccMm > fEccLimitMm;                         // 超限判不可用 / Above limit
bOk := TRUE;
FC_DL_PlasMultiCavityClampBal := bOk;

END_FUNCTION
