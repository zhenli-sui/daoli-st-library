(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvShadingDetect
 * 类型 (Type)           : FC（光伏组串遮挡判定：同朝向互比法）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 遮挡（树木、女儿墙、组件前后排阴影、鸟粪）无法靠单串
 *                         绝对值发现，必须"同朝向、同倾角、同一 MPPT 的组串
 *                         互相比较"。本件以组串电流中位数为参照，低于参照
 *                         rRatioTh 倍的判为受遮挡，并给遮挡比例。
 *                         现场价值：用中位数而不是平均数做参照，是因为并网点
 *                         一串严重遮挡时平均数会被拖低，导致其余组串看起来
 *                         都"正常"——实践中这是漏报的主因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61724-1（组串级
 *                         性能对比方法）与 GB/T 19964 运维监测要求独立实现；
 *                         未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 组串数 3~24；中位数取排序后中间值（偶数取两中值均值），
 *                         排序用插入排序实现，24 组开销可忽略。中位数 <0.05A
 *                         判无辐照，不判遮挡。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aCurrent  : ARRAY[0..23] OF REAL ｜ 同朝向各支路电流（A）
// [IN   ] nCount    : INT  ｜ 有效组串数 3~24
// [IN   ] rRatioTh  : REAL ｜ 遮挡判据（相对中位数），建议 0.90
// [OUT  ] rMedianA  : REAL ｜ 中位数电流（A）
// [OUT  ] nShadeCount : INT｜ 判为受遮挡的组串数
// [OUT  ] rShadePct : REAL ｜ 受遮挡组串占比（%）
// [OUT  ] nWorstIdx : INT  ｜ 电流最低的组串下标
// [OUT  ] bValid    : BOOL ｜ 可用于判定
// 调用示例 / usage: FC_DL_PvShadingDetect(aCurrent := aStrCur, nCount := 8,
//   rRatioTh := 0.90, rMedianA => rMed, nShadeCount => nShade,
//   rShadePct => rPct, nWorstIdx => nWorst, bValid => bOk);
//   IF bOk AND (rPct > 25.0) THEN 报"疑似遮挡，检查阵列前后排间距" END_IF
// 扫描周期 / scan:   纯函数；随组串采样（1~5s）调用；插入排序 24 组约 300 次比较
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_PvShadingDetect : INT
VAR_INPUT
    aCurrent : ARRAY[0..23] OF REAL;
    nCount   : INT;
    rRatioTh : REAL;
END_VAR
VAR_OUTPUT
    rMedianA    : REAL;
    nShadeCount : INT;
    rShadePct   : REAL;
    nWorstIdx   : INT;
    bValid      : BOOL;
END_VAR
VAR
    aSort : ARRAY[0..23] OF REAL;
    i     : INT;
    j     : INT;
    rT    : REAL;
    nCnt  : INT;
    nMid  : INT;
    rTh   : REAL;
END_VAR

FC_DL_PvShadingDetect := 0;
rMedianA := 0.0;
nShadeCount := 0;
rShadePct := 0.0;
nWorstIdx := -1;
bValid := FALSE;

IF (nCount >= 3) AND (nCount <= 24) THEN
    nCnt := nCount;
    (* 1) 复制并插入排序（升序），只排有效长度 *)
    FOR i := 0 TO nCnt - 1 DO
        aSort[i] := aCurrent[i];
    END_FOR
    FOR i := 1 TO nCnt - 1 DO
        rT := aSort[i];
        j := i - 1;
        WHILE (j >= 0) AND (aSort[j] > rT) DO
            aSort[j + 1] := aSort[j];
            j := j - 1;
        END_WHILE
        aSort[j + 1] := rT;
    END_FOR

    (* 2) 取中位数 *)
    nMid := nCnt / 2;
    IF (nCnt MOD 2) = 0 THEN
        rMedianA := (aSort[nMid - 1] + aSort[nMid]) / 2.0;
    ELSE
        rMedianA := aSort[nMid];
    END_IF

    IF rMedianA > 0.05 THEN
        bValid := TRUE;
        rTh := rMedianA * rRatioTh;
        nShadeCount := 0;
        nWorstIdx := 0;
        FOR i := 0 TO nCnt - 1 DO
            IF aCurrent[i] < rTh THEN
                nShadeCount := nShadeCount + 1;
            END_IF
            IF aCurrent[i] < aCurrent[nWorstIdx] THEN
                nWorstIdx := i;
            END_IF
        END_FOR
        rShadePct := INT_TO_REAL(nShadeCount) / INT_TO_REAL(nCnt) * 100.0;
    ELSE
        bValid := FALSE;
        nWorstIdx := -1;
    END_IF
END_IF

END_FUNCTION
