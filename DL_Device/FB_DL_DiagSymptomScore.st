(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagSymptomScore
 * 类型 (Type)           : FB（加权打分 + 归一化置信度）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 症状-根因概率打分：用「某症状在某根因下的典型权重」矩阵，把当前
 *                         出现的症状集合折算成各根因的得分，取最高者并给出归一化置信度。
 *                         与诊断树（布尔因果）互补——现场很多故障没有确定的先决条件，只有
 *                         「几条线索更指向哪个原因」，这时需要的是可解释的加权而不是硬判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据朴素贝叶斯分类的加权求和形式（症状
 *                         条件独立假设）与 IEC 60812（FMEA）中根因排序思路；权重需按机型
 *                         现场标定，本件只提供计算框架，不内置任何机型的结论；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；实数运算，
 *                         除零与负权重已处理。
 * 接口约定 (Contract)   : arWeight 采用行优先展平：下标 = 根因*6 + 症状，共 24 个；
 *                         症状位为 TRUE 时累加对应权重；置信度 = 最高分 / 全部分数之和
 *                         （分母为 0 时置信度置 0 并置 bNoEvidence）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] aSymptom   : ARRAY[0..5] OF BOOL ｜ 6 个症状位（振动大/温升高/电流偏/噪声/泄漏/启停异常）
// [IN   ] arWeight   : ARRAY[0..23] OF REAL ｜ 权重矩阵（4 根因 × 6 症状，行优先）
// [IN   ] rMinScore  : REAL ｜ 最低可信分（低于此分不给出结论）
// [OUT  ] nBestCause : INT ｜ 得分最高的根因下标；-1 无结论
// [OUT  ] rBestScore : REAL ｜ 最高分
// [OUT  ] rConfidence: REAL ｜ 置信度 0~1
// [OUT  ] arScore    : ARRAY[0..3] OF REAL ｜ 各根因得分（HMI 可画条形图）
// [OUT  ] bNoEvidence: BOOL ｜ 无任何症状成立
// [OUT  ] bLowConf   : BOOL ｜ 有症状但最高分低于 rMinScore
// 调用示例 / usage: fbSym(bEn := TRUE, aSymptom := aSym, arWeight := arW, rMinScore := 0.6);
//   IF fbSym.nBestCause >= 0 THEN sCause := aCauseName[fbSym.nBestCause]; END_IF
// 扫描周期 / scan:  每周期调用一次；权重矩阵随配方装载，切换机型时整表替换
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagSymptomScore
VAR_INPUT
    bEn       : BOOL;
    aSymptom  : ARRAY[0..5] OF BOOL;
    arWeight  : ARRAY[0..23] OF REAL;
    rMinScore : REAL;
END_VAR
VAR_OUTPUT
    nBestCause   : INT;
    rBestScore   : REAL;
    rConfidence  : REAL;
    arScore      : ARRAY[0..3] OF REAL;
    bNoEvidence  : BOOL;
    bLowConf     : BOOL;
END_VAR
VAR
    c        : INT;
    s        : INT;
    nIdx     : INT;
    rW       : REAL;
    rSum     : REAL;
    rBest    : REAL;
    nBest    : INT;
    nActive  : INT;
END_VAR

nBestCause := -1;
rBestScore := 0.0;
rConfidence := 0.0;
bNoEvidence := FALSE;
bLowConf := FALSE;
FOR c := 0 TO 3 DO
    arScore[c] := 0.0;
END_FOR;

IF NOT bEn THEN
    RETURN;
END_IF;

nActive := 0;
FOR s := 0 TO 5 DO
    IF aSymptom[s] THEN
        nActive := nActive + 1;
    END_IF;
END_FOR;

IF nActive = 0 THEN
    bNoEvidence := TRUE;
    RETURN;
END_IF;

rSum := 0.0;
rBest := 0.0;
nBest := -1;

FOR c := 0 TO 3 DO
    rW := 0.0;
    FOR s := 0 TO 5 DO
        IF aSymptom[s] THEN
            nIdx := c * 6 + s;
            IF arWeight[nIdx] > 0.0 THEN
                rW := rW + arWeight[nIdx];
            END_IF;
        END_IF;
    END_FOR;
    arScore[c] := rW;
    rSum := rSum + rW;
    IF rW > rBest THEN
        rBest := rW;
        nBest := c;
    END_IF;
END_FOR;

rBestScore := rBest;

IF rSum <= 0.0 THEN
    bLowConf := TRUE;                              (* 有权重但全为 0：配置问题 *)
    RETURN;
END_IF;

rConfidence := rBest / rSum;

IF rBest < rMinScore THEN
    bLowConf := TRUE;                              (* 证据不足，不给结论 *)
    RETURN;
END_IF;

nBestCause := nBest;

END_FUNCTION_BLOCK
