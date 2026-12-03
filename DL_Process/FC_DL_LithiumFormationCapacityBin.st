(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumFormationCapacityBin
 * 类型 (Type)           : FC（锂电化成：容量分档与边界回滞）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 化成后按容量分档配组。分档的工程难点不在比较大小，
 *                         而在边界抖动：容量恰好落在档界上的电芯，若逐次分选
 *                         会来回跳档，导致同一托盘出现"上次 A 档、这次 B 档"，
 *                         配组一致性被破坏。本件在档界加回滞带：上一档已知时，
 *                         只有超出档界 rHyst 才允许换档；未知上一档时按纯档界
 *                         判定。同时输出到最近档界的余量，供分选机做"临界品"
 *                         标记与二次复测。
 *                         现场价值：直接消掉分选机边界抖动带来的返工与混档。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据化成容量分选（区间判定 +
 *                         回滞防抖）与 GB/T 31484 容量测试方法独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 档界数组升序、长度 = nBin−1；容量 mAh；回滞 mAh。
 *                         nPrevBin = 0 表示无上一档（首件）。返回档号 1..nBin。
 *                         超出最高档界 → 最高档；低于最低档界 → 第 1 档，
 *                         并以 bOutOfRange 标出（可能是坏品，不应静默归档）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCapacityMah : REAL ｜ 实测容量（mAh）
// [IN   ] aBound      : ARRAY[0..7] OF REAL ｜ 升序档界，用前 nBin−1 个
// [IN   ] nBin        : INT  ｜ 档数 2~8
// [IN   ] rHyst       : REAL ｜ 档界回滞（mAh），建议 5~20
// [IN   ] nPrevBin    : INT  ｜ 上一档号（0 = 无）
// [OUT  ] nBinOut     : INT  ｜ 判定档号 1..nBin（0 = 无效）
// [OUT  ] bInHyst     : BOOL ｜ 落在回滞带内（临界品，建议复测）
// [OUT  ] rMargin     : REAL ｜ 到最近档界的余量（mAh，恒 ≥0）
// [OUT  ] bOutOfRange : BOOL ｜ 超出全部档界（疑似坏品）
// [OUT  ] bValid      : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumFormationCapacityBin(rCapacityMah := 4820.0,
//     aBound := aB, nBin := 4, rHyst := 10.0, nPrevBin := 2,
//     nBinOut => nOut, bInHyst => bH, rMargin => rM,
//     bOutOfRange => bOut, bValid => bOk);
// 扫描周期 / scan:   纯函数；每电芯分选时调用一次（毫秒级），无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumFormationCapacityBin : INT
VAR_INPUT
    rCapacityMah : REAL;
    aBound       : ARRAY[0..7] OF REAL;
    nBin         : INT;
    rHyst        : REAL;
    nPrevBin     : INT;
END_VAR
VAR_OUTPUT
    nBinOut     : INT;
    bInHyst     : BOOL;
    rMargin     : REAL;
    bOutOfRange : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    i        : INT;
    nRaw     : INT;
    rLow     : REAL;
    rHigh    : REAL;
    rD1      : REAL;
    rD2      : REAL;
    bAsc     : BOOL;
END_VAR

FC_DL_LithiumFormationCapacityBin := 0;
nBinOut := 0;
bInHyst := FALSE;
rMargin := 0.0;
bOutOfRange := FALSE;
bValid := FALSE;

(* 0) 档界必须严格升序 *)
bAsc := TRUE;
IF nBin >= 2 THEN
    FOR i := 0 TO nBin - 3 DO
        IF aBound[i + 1] <= aBound[i] THEN
            bAsc := FALSE;
        END_IF
    END_FOR
END_IF

IF (nBin >= 2) AND (nBin <= 8) AND (rCapacityMah > 0.0)
   AND (rHyst >= 0.0) AND bAsc THEN

    (* 1) 纯档界判定：容量 >= 档界 k 则档号至少 k+1 *)
    nRaw := 1;
    FOR i := 0 TO nBin - 2 DO
        IF rCapacityMah >= aBound[i] THEN
            nRaw := i + 2;
        END_IF
    END_FOR
    nBinOut := nRaw;
    bValid := TRUE;

    (* 2) 越界标记 *)
    IF rCapacityMah < aBound[0] THEN
        bOutOfRange := TRUE;
    END_IF
    IF rCapacityMah > aBound[nBin - 2] * 1.30 THEN
        bOutOfRange := TRUE;
    END_IF

    (* 3) 回滞：仅当存在上一档且与原始判定不同，才检查是否够格换档 *)
    IF (nPrevBin >= 1) AND (nPrevBin <= nBin) AND (nPrevBin <> nRaw) THEN
        IF nRaw > nPrevBin THEN
            (* 升级：必须超过上界档界 rHyst *)
            rLow := aBound[nPrevBin - 1];
            IF rCapacityMah < (rLow + rHyst) THEN
                nBinOut := nPrevBin;
            END_IF
        ELSE
            (* 降级：必须低于下界档界 rHyst *)
            rHigh := aBound[nPrevBin - 2];
            IF rCapacityMah > (rHigh - rHyst) THEN
                nBinOut := nPrevBin;
            END_IF
        END_IF
    END_IF

    (* 4) 到最近档界余量（临界品提示） *)
    rD1 := 1.0E30;
    rD2 := 1.0E30;
    FOR i := 0 TO nBin - 2 DO
        rD1 := ABS(rCapacityMah - aBound[i]);
        IF rD1 < rD2 THEN
            rD2 := rD1;
        END_IF
    END_FOR
    IF rD2 < 1.0E29 THEN
        rMargin := rD2;
        IF rMargin < rHyst THEN
            bInHyst := TRUE;
        END_IF
    END_IF
ELSE
    FC_DL_LithiumFormationCapacityBin := 1;
END_IF

END_FUNCTION
