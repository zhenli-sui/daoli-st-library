(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackCaseCountBalanceChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   装箱工位计数平衡校验（进料 = 装好 + 剔除 + 在制 + 损耗）。
 *   计数不平衡是包装线最常见的「账实不符」来源，通常由剔除气缸漏计或光电抖动造成。
 *   本件按四项对账并给出偏差数与偏差率，超过阈值提示停线核对。
 *   注意：在制数是瞬时量，必须在同一时刻采样，否则天然不平衡。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据包装线计数对账（物料平衡）通用做法与 OEE 良品率统计口径
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 各项计数 0..1000000；阈值 0..10000 件
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nInfeed            : DINT   ｜ 进料计数
// [IN  ] nPacked            : DINT   ｜ 装箱完成计数
// [IN  ] nRejected          : DINT   ｜ 剔除计数
// [IN  ] nInProcess         : DINT   ｜ 在制（当前线上）计数
// [IN  ] nTolPcs            : DINT   ｜ 允许偏差 件
// [OUT ] nDiff              : DINT   ｜ 偏差 件（进料 − 三项和）
// [OUT ] rDiffPct           : REAL   ｜ 偏差率 %
// [OUT ] bBalanced          : BOOL   ｜ 在阈值内
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: diff = infeed - (packed+rejected+inprocess)；pct = diff/infeed*100
// 调用示例 / usage:
//   bOk := FC_DL_PackCaseCountBalanceChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackCaseCountBalanceChk : BOOL
VAR_INPUT
    nInfeed        : DINT   ;  // 进料计数
    nPacked        : DINT   ;  // 装箱完成计数
    nRejected      : DINT   ;  // 剔除计数
    nInProcess     : DINT   ;  // 在制（当前线上）计数
    nTolPcs        : DINT   ;  // 允许偏差 件

END_VAR
VAR_OUTPUT
    nDiff          : DINT   ;  // 偏差 件（进料 − 三项和）
    rDiffPct       : REAL   ;  // 偏差率 %
    bBalanced      : BOOL   ;  // 在阈值内
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    nSum           : DINT   ;  // 三项之和
END_VAR
VAR CONSTANT
    DL_PCT_MAX           : REAL   := 100.0      ;  // 百分比满值

END_VAR
    bOk := FALSE;
    bBalanced := FALSE;
    nDiff := 0;
    rDiffPct := 0.0;

    // 任一计数为负说明计数器回绕或初始化错误
    IF (nInfeed < 0) OR (nPacked < 0) OR (nRejected < 0) OR (nInProcess < 0) THEN
        RETURN;
    END_IF;
    IF nInfeed = 0 THEN
        RETURN;
    END_IF;
    IF nTolPcs < 0 THEN
        RETURN;
    END_IF;

    nSum := nPacked + nRejected + nInProcess;
    nDiff := nInfeed - nSum;

    // 偏差率按进料为基；取绝对值便于与阈值比较
    rDiffPct := DINT_TO_REAL(nDiff) / DINT_TO_REAL(nInfeed) * DL_PCT_MAX;
    IF rDiffPct < 0.0 THEN
        rDiffPct := -rDiffPct;
    END_IF;

    // 阈值用绝对件数判定：小批量时百分比会放大噪声
    IF nDiff <= nTolPcs AND nDiff >= -nTolPcs THEN
        bBalanced := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_PackCaseCountBalanceChk := bOk;
END_FUNCTION
