(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagCounterfactualIsolate
 * 类型 (Type)           : FB（无内部状态，每拍重算）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·反事实定位
 * 功能 (Function)       :
 *   反事实根因定位：对每个当前成立的报警 i，假设"若 i 不成立"，沿因果边传播，
 *   看其余成立的报警是否全部消失。若全部消失，i 即根因候选。这是"若没有它，
 *   还会不会报"的直接实现，比按优先级或按时间排序可靠得多——首出件在级联
 *   振荡里经常抓错，反事实判据不看时序只看结构。
 *   多候选（>1）说明因果表不足，输出 bUnique=FALSE，交人工补表，不硬猜。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Pearl 反事实推断（Causality,
 *                         2009 第 7 章 do-演算）与 IEC 61508-7 附录 D 故障传播分析
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯布尔/位掩码
 * 接口约定 (Contract)   : aEdge[i] bit k = 1 表示 i 引发 k；两跳传播覆盖常见级联
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aActive[1..8] : 当前成立的报警
//   aEdge[1..8]   : 因果掩码 [0..255]
//   bRun          : 使能；FALSE 时输出保持上次结果
// 计算口径 / formula:
//   cand(i) = active(i) AND ∀k≠i (active(k) -> k ∈ closure2(i))
// 调用示例 / usage:
//   fbCf(aActive := aA, aEdge := aE, bRun := TRUE, nRootNode => nRoot,
//        bUnique => bUniq, nCandCount => nC);
// 扫描周期 / 报警扫描周期（100..500 ms）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagCounterfactualIsolate
VAR_INPUT
    aActive : ARRAY[1..8] OF BOOL;
    aEdge   : ARRAY[1..8] OF INT;
    bRun    : BOOL;
END_VAR
VAR_OUTPUT
    nCandCount : INT;     // 根因候选数
    nCandMask  : INT;     // 候选位掩码
    nRootNode  : INT;     // 首个候选节点（0 表示无）
    bUnique    : BOOL;    // 唯一根因
    bConfigErr : BOOL;    // 因果表越界
    nActiveCnt : INT;
END_VAR
VAR
    aC : ARRAY[1..8] OF INT;
    i : INT;
    k : INT;
    j : INT;
    p : INT;
    nBit : INT;
    nMask : INT;
    bAllGone : BOOL;
END_VAR

IF NOT bRun THEN
    RETURN;
END_IF;

// 段 1｜预置与校验
bConfigErr := FALSE;
nActiveCnt := 0;
FOR i := 1 TO 8 DO
    aC[i] := 0;
    IF aActive[i] THEN
        nActiveCnt := nActiveCnt + 1;
    END_IF;
    IF (aEdge[i] < 0) OR (aEdge[i] > 255) THEN
        bConfigErr := TRUE;
    END_IF;
END_FOR;
IF bConfigErr THEN
    nCandCount := 0;
    nCandMask := 0;
    nRootNode := 0;
    bUnique := FALSE;
    RETURN;
END_IF;

// 段 2｜无报警或单条报警
IF nActiveCnt = 0 THEN
    nCandCount := 0; nCandMask := 0; nRootNode := 0; bUnique := FALSE;
    RETURN;
END_IF;

// 段 3｜逐节点反事实检验（含两跳闭包）
nCandCount := 0;
nCandMask := 0;
nRootNode := 0;
FOR i := 1 TO 8 DO
    IF aActive[i] THEN
        // 三跳闭包（i 自身 + 边传播 3 次）
        FOR k := 1 TO 8 DO
            aC[k] := aEdge[k];
        END_FOR;
        nMask := 0;
        nBit := 1;
        FOR j := 1 TO i - 1 DO
            nBit := nBit * 2;
        END_FOR;
        nMask := nBit;                       // 先含自身
        FOR p := 1 TO 3 DO
            FOR k := 1 TO 8 DO
                nBit := 1;
                FOR j := 1 TO k - 1 DO
                    nBit := nBit * 2;
                END_FOR;
                IF ((nMask / nBit) MOD 2) = 1 THEN
                    nMask := nMask OR aC[k];
                END_IF;
            END_FOR;
        END_FOR;
        // 其余报警必须都在闭包内
        bAllGone := TRUE;
        FOR k := 1 TO 8 DO
            IF aActive[k] AND (k <> i) THEN
                nBit := 1;
                FOR j := 1 TO k - 1 DO
                    nBit := nBit * 2;
                END_FOR;
                IF ((nMask / nBit) MOD 2) = 0 THEN
                    bAllGone := FALSE;
                END_IF;
            END_IF;
        END_FOR;
        IF bAllGone THEN
            nCandCount := nCandCount + 1;
            nBit := 1;
            FOR j := 1 TO i - 1 DO
                nBit := nBit * 2;
            END_FOR;
            nCandMask := nCandMask OR nBit;
            IF nRootNode = 0 THEN
                nRootNode := i;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

bUnique := (nCandCount = 1);
END_FUNCTION_BLOCK
