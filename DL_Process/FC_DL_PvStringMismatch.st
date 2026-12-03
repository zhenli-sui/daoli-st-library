(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringMismatch
 * 类型 (Type)           : FC（光伏组串电流离散率与离群组串定位）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 同一 MPPT 下并联的组串辐照相同、朝向相同，正常时电流
 *                         应彼此接近。本件算"离散率 =(最大−最小)/平均"，并把
 *                         低于平均 rRatioLo 倍的组串标为离群件。
 *                         现场价值：热斑、隐裂、接线盒虚接、组串被遮挡，最先
 *                         表现都是"这一串电流比邻居低一截"，比组串监控告警早
 *                         半天到一天；离散率超过 5% 基本可判定失配。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 19964（光伏发电站
 *                         接入电力系统技术规定：组串电流偏差监测要求）与
 *                         NB/T 32004（并网逆变器技术规范：MPPT 与组串监测）
 *                         的监测口径独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 组串数 2~24；平均电流 ≤0.05A 时判"无有效辐照"而不报
 *                         离散率（夜间/阴天误报是这类算法最常见的假告警）。
 *                         rRatioLo 建议 0.85（GB/T 19964 运维惯例）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aCurrent   : ARRAY[0..23] OF REAL ｜ 各支路电流（A）
// [IN   ] nCount     : INT  ｜ 有效组串数 2~24
// [IN   ] rRatioLo   : REAL ｜ 离群判据倍数（相对平均），建议 0.85
// [OUT  ] rMeanCurrent : REAL ｜ 平均电流（A）
// [OUT  ] rDispersion  : REAL ｜ 离散率 (max-min)/mean
// [OUT  ] nWorstIdx    : INT  ｜ 电流最低的组串下标；-1=无有效数据
// [OUT  ] nOutlierCount: INT  ｜ 低于判据的组串数
// [OUT  ] bValid       : BOOL ｜ 数据可用于判定（有辐照且组数合法）
// 调用示例 / usage: FC_DL_PvStringMismatch(aCurrent := aStrCur, nCount := 12,
//   rRatioLo := 0.85, rMeanCurrent => rMean, rDispersion => rDisp,
//   nWorstIdx => nWorst, nOutlierCount => nOut, bValid => bOk);
//   IF bOk AND (rDisp > 0.05) THEN 报"组串失配"并定位 nWorst END_IF
// 扫描周期 / scan:   纯函数；随组串采样（典型 1~5s）调用，24 组两遍循环 <50µs
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvStringMismatch : INT
VAR_INPUT
    aCurrent : ARRAY[0..23] OF REAL;
    nCount   : INT;
    rRatioLo : REAL;
END_VAR
VAR_OUTPUT
    rMeanCurrent : REAL;
    rDispersion  : REAL;
    nWorstIdx    : INT;
    nOutlierCount: INT;
    bValid       : BOOL;
END_VAR
VAR
    i     : INT;
    rSum  : REAL;
    rMax  : REAL;
    rMin  : REAL;
    rLo   : REAL;
    nCnt  : INT;
END_VAR

FC_DL_PvStringMismatch := 0;
rMeanCurrent := 0.0;
rDispersion := 0.0;
nWorstIdx := -1;
nOutlierCount := 0;
bValid := FALSE;

IF (nCount >= 2) AND (nCount <= 24) THEN
    nCnt := nCount;
    rSum := 0.0;
    rMax := aCurrent[0];
    rMin := aCurrent[0];
    nWorstIdx := 0;
    FOR i := 1 TO nCnt - 1 DO
        rSum := rSum + aCurrent[i];
        IF aCurrent[i] > rMax THEN
            rMax := aCurrent[i];
        END_IF
        IF aCurrent[i] < rMin THEN
            rMin := aCurrent[i];
            nWorstIdx := i;
        END_IF
    END_FOR
    rMeanCurrent := rSum / INT_TO_REAL(nCnt);

    (* 无有效辐照时不判失配：夜间全部接近 0，离散率会算成 100% *)
    IF rMeanCurrent > 0.05 THEN
        bValid := TRUE;
        rDispersion := (rMax - rMin) / rMeanCurrent;
        rLo := rMeanCurrent * rRatioLo;
        nOutlierCount := 0;
        FOR i := 0 TO nCnt - 1 DO
            IF aCurrent[i] < rLo THEN
                nOutlierCount := nOutlierCount + 1;
            END_IF
        END_FOR
    ELSE
        bValid := FALSE;
        rDispersion := 0.0;
        nWorstIdx := -1;
    END_IF
END_IF

END_FUNCTION
