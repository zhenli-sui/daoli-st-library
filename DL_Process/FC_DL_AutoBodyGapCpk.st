(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoBodyGapCpk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·尺寸质量
 * 功能 (Function)       :
 *   白车身间隙/面差过程能力：均值、样本标准差、双侧 Cpk。
 *   Cpk 取 min((USL−μ)/3σ, (μ−LSL)/3σ)，两侧都算——只算单侧是常见的偷懒，
 *   间隙偏大（漏水异响）与偏小（关门力大）都是缺陷，不能只看一边。
 *   σ=0（全部同值）时 Cpk 置 999 并在 bSigmaZero 标出：真实产线不会出现，
 *   出现说明测量被截断（比如千分尺分辨率 0.1 mm 读成同一值），需要先查量具。
 *   Cpk < 1.33 判过程能力不足，与 PPAP 要求的 Ppk ≥1.67 区分开：前者是稳态能力，后者是初期能力。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；GB/T 19804、IATF 16949 第 9.1.1.1 节（过程能力）、AIAG SPC 手册第 2 版（Cpk/Ppk 判据）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；样本数越界或规格上下限倒置返回 FALSE；σ=0 时 Cpk=999 且置 bSigmaZero
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] n             : INT                      ｜ 样本数 5..32
// [IN  ] aVal_mm       : ARRAY[0..31] OF REAL     ｜ 实测间隙/面差 mm
// [IN  ] fLsl          : REAL                     ｜ 规格下限 mm
// [IN  ] fUsl          : REAL                     ｜ 规格上限 mm
// [OUT ] fMean         : REAL                     ｜ 均值 mm
// [OUT ] fSigma        : REAL                     ｜ 样本标准差 mm
// [OUT ] fCpk          : REAL                     ｜ 双侧过程能力指数
// [OUT ] bSigmaZero    : BOOL                     ｜ 标准差为 0（疑量具分辨率）
// [OUT ] bCapable      : BOOL                     ｜ Cpk ≥ 1.33
// 计算口径 / formula: σ=√(Σ(x−μ)²/(n−1))；Cpk=min((USL−μ),(μ−LSL))/(3σ)
// 调用示例 / usage:
//   bOk := FC_DL_AutoBodyGapCpk(n := 20, aVal_mm := aG, fLsl := 3.5, fUsl := 5.0,
//            fMean => fM, fSigma => fS, fCpk => fC, bSigmaZero => bZ, bCapable => bCap);
//   // μ=4.18、σ=0.16：上侧 (5.0−4.18)/0.48=1.71，下侧 (4.18−3.5)/0.48=1.42 → Cpk=1.42 合格
//   // 若只看上侧会报 1.71，把“偏下限”的风险藏掉
// 扫描周期 / scan:  每班或每 50 台统计一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoBodyGapCpk : BOOL
VAR_INPUT
    n              : INT;
    aVal_mm        : ARRAY[0..31] OF REAL;
    fLsl           : REAL;
    fUsl           : REAL;
END_VAR
VAR_OUTPUT
    fMean          : REAL;
    fSigma         : REAL;
    fCpk           : REAL;
    bSigmaZero     : BOOL;
    bCapable       : BOOL;
END_VAR
VAR
    i              : INT;
    fSum           : REAL;
    fVar           : REAL;
    fUp            : REAL;
    fLo            : REAL;
    fM             : REAL;
END_VAR
FC_DL_AutoBodyGapCpk := FALSE;
fMean := 0.0; fSigma := 0.0; fCpk := 0.0; bSigmaZero := FALSE; bCapable := FALSE;

// 段 1｜输入域
IF (n < 5) OR (n > 32) THEN
    RETURN;
END_IF;
IF fUsl <= fLsl THEN
    RETURN;
END_IF;

// 段 2｜均值
fSum := 0.0;
FOR i := 0 TO n - 1 DO
    fSum := fSum + aVal_mm[i];
END_FOR;
fM := fSum / INT_TO_REAL(n);
fMean := fM;

// 段 3｜样本标准差
fVar := 0.0;
FOR i := 0 TO n - 1 DO
    fVar := fVar + (aVal_mm[i] - fM) * (aVal_mm[i] - fM);
END_FOR;
fSigma := SQRT(fVar / INT_TO_REAL(n - 1));

// 段 4｜双侧 Cpk；σ=0 时不可算，标出并给 999
IF fSigma < 1.0E-6 THEN
    bSigmaZero := TRUE;
    fCpk := 999.0;
    bCapable := TRUE;
    FC_DL_AutoBodyGapCpk := TRUE;
    RETURN;
END_IF;
fUp := (fUsl - fM) / (3.0 * fSigma);
fLo := (fM - fLsl) / (3.0 * fSigma);
IF fUp < fLo THEN
    fCpk := fUp;
ELSE
    fCpk := fLo;
END_IF;
IF fCpk >= 1.33 THEN
    bCapable := TRUE;
END_IF;
FC_DL_AutoBodyGapCpk := TRUE;
END_FUNCTION
