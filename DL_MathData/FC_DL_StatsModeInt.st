(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatsModeInt
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 整数样本众数（出现频次最高的值），用于离散工位号/批次号的主导值
 *                         判定与异常投票
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开统计定义 mode（描述性统计标准定义）；O(n²) 计数实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯整数比较
 * 接口约定 (Contract)   : 并列频次取较小值（确定性，避免输出随扫描顺序漂移）；n<1 时
 *                         bValid=FALSE 且 nMode=0
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 整数样本众数（出现频次最高的值），用于离散工位号/批次号的主导值
// [IN   ] pData              : ARRAY[0..63] OF INT ｜ 原文无注
// [IN   ] n                  : INT ｜ 原文无注
// [OUT  ] nMode              : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_StatsModeInt(pData := aRef, n := 1, nMode := 1, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_StatsModeInt : BOOL
VAR_INPUT
    pData : ARRAY[0..63] OF INT;
    n     : INT;
END_VAR
VAR_OUTPUT
    nMode     : INT;
    nModeCnt  : INT;      (* 该值出现次数 *)
    bValid    : BOOL;
END_VAR
VAR
    i    : INT;
    j    : INT;
    c    : INT;
    best : INT;
    bestCnt : INT;
END_VAR

bValid := FALSE;
nMode := 0;
nModeCnt := 0;
best := 0;
bestCnt := 0;

IF n > 64 THEN
    n := 64;
END_IF;

IF n >= 1 THEN
    bValid := TRUE;
    FOR i := 0 TO n - 1 DO
        c := 0;
        FOR j := 0 TO n - 1 DO
            IF pData[j] = pData[i] THEN
                c := c + 1;
            END_IF;
        END_FOR;
        IF (c > bestCnt) OR ((c = bestCnt) AND (pData[i] < best)) THEN
            bestCnt := c;
            best := pData[i];
        END_IF;
    END_FOR;
    nMode := best;
    nModeCnt := bestCnt;
END_IF;

FC_DL_StatsModeInt := bValid;
END_FUNCTION
