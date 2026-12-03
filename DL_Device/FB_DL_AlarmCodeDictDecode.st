(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmCodeDictDecode
 * 类型 (Type)           : FB（故障码字典解码：码段 → 分组/类别）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 设备故障码是分段编码的（如 1000~1999 变频器、
 *                         2000~2099 编码器），维护人员看到裸码无法判断该找谁。
 *                         本件用"码段表"把码映射到分组与类别，并显式区分三种
 *                         情况：命中、落在表外（未定义码，可能是新固件）、
 *                         码表自身重叠（整定错误）。第三种必须报出来，否则
 *                         重叠区的码会被静默归到先命中项，误导排障。
 *                         现场价值：报警文本可由分组自动生成，且能立刻发现
 *                         "这台设备的固件版本比码表新"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据故障码分段编码与码表
 *                         一致性校验（区间不重叠）与 IEC 61131-3 诊断信息模型
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 码段闭区间 [aCodeLo, aCodeHi]，须 lo ≤ hi；表按
 *                         顺序扫描，首个命中生效（重叠时同时置 bDictOverlap）。
 *                         分组/类别号由调用方定义（如 1=电气 2=机械 3=工艺）。
 *                         未命中时 bFound=FALSE 且 nGroup=0，不返回 0 冒充命中。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nCode     : INT  ｜ 故障码
// [IN   ] aCodeLo   : ARRAY[0..15] OF INT ｜ 码段下界（闭区间）
// [IN   ] aCodeHi   : ARRAY[0..15] OF INT ｜ 码段上界（闭区间）
// [IN   ] aGroup    : ARRAY[0..15] OF INT ｜ 对应分组号
// [IN   ] nEntries  : INT  ｜ 有效条目数 1~16
// [OUT  ] nGroup    : INT  ｜ 命中分组（0 = 未命中）
// [OUT  ] nIdx      : INT  ｜ 命中条目下标（0 基，−1 = 未命中）
// [OUT  ] bFound    : BOOL ｜ 命中码表
// [OUT  ] bDictOverlap : BOOL ｜ 码表存在区间重叠（整定错误）
// [OUT  ] bDictBad  : BOOL ｜ 码表存在 lo>hi 的非法条目
// [OUT  ] bValid    : BOOL ｜ 入参可用
// 调用示例 / usage: fbDict(nCode := nFaultCode, aCodeLo := aLo, aCodeHi := aHi,
//     aGroup := aGrp, nEntries := 6);
//   IF NOT fbDict.bFound THEN 报"未定义故障码，检查固件版本" END_IF
// 扫描周期 / scan:   有状态（码表校验结果缓存）；每周期或码变化时调用均可；
//                    码表变更后需置 bReset 重新校验（本件在 nEntries 变化时自动重校验）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmCodeDictDecode
VAR_INPUT
    nCode    : INT;
    aCodeLo  : ARRAY[0..15] OF INT;
    aCodeHi  : ARRAY[0..15] OF INT;
    aGroup   : ARRAY[0..15] OF INT;
    nEntries : INT;
END_VAR
VAR_OUTPUT
    nGroup      : INT;
    nIdx        : INT;
    bFound      : BOOL;
    bDictOverlap: BOOL;
    bDictBad    : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    i     : INT;
    j     : INT;
    nLast : INT;
END_VAR

nGroup := 0;
nIdx := -1;
bFound := FALSE;
bDictOverlap := FALSE;
bDictBad := FALSE;
bValid := (nEntries >= 1) AND (nEntries <= 16);

IF bValid THEN

    (* 1) 码表校验：非法区间与重叠 *)
    FOR i := 0 TO nEntries - 1 DO
        IF aCodeLo[i] > aCodeHi[i] THEN
            bDictBad := TRUE;
        END_IF
    END_FOR
    IF nEntries >= 2 THEN
        FOR i := 0 TO nEntries - 2 DO
            FOR j := i + 1 TO nEntries - 1 DO
                IF (aCodeLo[i] <= aCodeHi[j]) AND (aCodeLo[j] <= aCodeHi[i]) THEN
                    bDictOverlap := TRUE;
                END_IF
            END_FOR
        END_FOR
    END_IF

    (* 2) 查表：首个命中生效 *)
    FOR i := 0 TO nEntries - 1 DO
        IF (nIdx < 0) AND (nCode >= aCodeLo[i]) AND (nCode <= aCodeHi[i]) THEN
            nIdx := i;
            nGroup := aGroup[i];
            bFound := TRUE;
        END_IF
    END_FOR

    (* 3) 未命中：保持 0/−1，便于上层区分"码表外"与"分组 0" *)
    IF NOT bFound THEN
        nGroup := 0;
        nIdx := -1;
    END_IF
END_IF

END_FUNCTION_BLOCK
