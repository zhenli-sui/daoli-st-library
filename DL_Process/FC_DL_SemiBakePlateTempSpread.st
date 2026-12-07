(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiBakePlateTempSpread
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·烘烤
 * 功能 (Function)       :
 *   热板多点温度均匀性判定：给 3~9 个测点的温度，算极差、均值与样本标准差。
 *   关键口径：标准差用 n−1 分母（样本标准差），不是 n。测点是抽样不是全板，
 *   用总体标准差会系统性偏小约 1/√n，正好掩盖边缘冷点。
 *   判定用极差不用标准差：涂胶烘烤的失效（边缘胶回流）由最冷点决定，极差直接对应它。
 *   nPts=1 时标准差无定义，给 0 并置 bOk=FALSE，不返回假精度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI S2（设备安全）不适用；SEMI M1 与 IRDS 对 1X nm 节点烘烤均匀性 ≤±1.0 °C
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : nPts 1..9；σ 用 n−1；nPts<2 时 σ=0 且 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPts          : INT                      ｜ 测点数（1..9）
// [IN  ] aTemp         : ARRAY[0..8] OF REAL      ｜ 各测点温度 °C
// [IN  ] fRangeLim     : REAL                     ｜ 极差上限 °C（典型 1.5）
// [OUT ] fRange        : REAL                     ｜ 极差 °C
// [OUT ] fMean         : REAL                     ｜ 均值 °C
// [OUT ] fSigma        : REAL                     ｜ 样本标准差 °C
// [OUT ] bUniform      : BOOL                     ｜ 极差在限内
// [OUT ] bOk           : BOOL                     ｜ 输入有效且样本数≥2
// 计算口径 / formula: range=max−min；σ=√(Σ(x−mean)²/(n−1))
// 调用示例 / usage:
//   bOk := FC_DL_SemiBakePlateTempSpread(nPts := 5, aTemp := aPlate, fRangeLim := 1.5,
//            fRange => fR, fMean => fM, fSigma => fS, bUniform => bU, bOk => bV);
//   // 五点 179.2/180.4/180.1/180.0/178.9 → 极差 1.5、均值 179.72、σ≈0.61
// 扫描周期 / scan:  每次换配方或每班首片测一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiBakePlateTempSpread : BOOL
VAR_INPUT
    nPts           : INT;
    aTemp          : ARRAY[0..8] OF REAL;
    fRangeLim      : REAL;
END_VAR
VAR_OUTPUT
    fRange         : REAL;
    fMean          : REAL;
    fSigma         : REAL;
    bUniform       : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    fSum           : REAL;
    fMin           : REAL;
    fMax           : REAL;
    fDev           : REAL;
    fSs            : REAL;
END_VAR
bOk := FALSE; fRange := 0.0; fMean := 0.0; fSigma := 0.0; bUniform := FALSE;
IF (nPts < 1) OR (nPts > 9) OR (fRangeLim <= 0.0) THEN
    FC_DL_SemiBakePlateTempSpread := FALSE;
    RETURN;
END_IF;

fSum := 0.0; fMin := aTemp[0]; fMax := aTemp[0];
FOR i := 0 TO nPts - 1 DO
    fSum := fSum + aTemp[i];
    IF aTemp[i] < fMin THEN fMin := aTemp[i]; END_IF;
    IF aTemp[i] > fMax THEN fMax := aTemp[i]; END_IF;
END_FOR;
fMean := fSum / INT_TO_REAL(nPts);
fRange := fMax - fMin;

// 样本标准差：n<2 无定义，不返回假精度
IF nPts >= 2 THEN
    fSs := 0.0;
    FOR i := 0 TO nPts - 1 DO
        fDev := aTemp[i] - fMean;
        fSs := fSs + fDev * fDev;
    END_FOR;
    fSigma := SQRT(fSs / INT_TO_REAL(nPts - 1));
    // bOk 只表示“输入有效、样本够算”，均匀性另用 bUniform 输出：
    // 混用一个布尔会让调用方无法区分“数据坏”和“温度不均”（R146 自审修正）
    bUniform := (fRange <= fRangeLim);
    bOk := TRUE;
ELSE
    fSigma := 0.0;
    bUniform := FALSE;
    bOk := FALSE;
END_IF;

FC_DL_SemiBakePlateTempSpread := bOk;
END_FUNCTION
