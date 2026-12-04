(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmCauseChainSuppress
 * 类型 (Type)           : FB（有状态，需保留上一拍抑制结果）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·因果抑制
 * 功能 (Function)       :
 *   根因成立时抑制其派生报警。用两轮传播覆盖"直接 + 二级"派生（8 节点规模的
 *   现场因果链极少超过 2 跳），并保证抑制不改变原始报警状态——只屏蔽呈现，
 *   不屏蔽记录，否则事后追查会丢证据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 9.3 节
 *                         （alarm suppression by design / cause-effect）与
 *                         EEMUA 191 第 7 章报警关联处理
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯布尔/位掩码
 * 接口约定 (Contract)   : aEdge[i] bit k = 1 表示 i 成立则抑制 k
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aActive[1..8] : 原始报警（不被本组件改写）
//   aEdge[1..8]   : 因果掩码 0..255
// 计算口径 / formula:
//   pass1: active[i] -> supp[k] for k in edge[i]
//   pass2: supp[k] 再次按 edge 传播（覆盖二级派生）
// 调用示例 / usage:
//   fbSup(aActive := aA, aEdge := aE, aSupp => aS, nSuppCount => nCnt);
// 扫描周期 / 每 100 ms（报警扫描周期内）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmCauseChainSuppress
VAR_INPUT
    aActive : ARRAY[1..8] OF BOOL;   // 原始报警
    aEdge   : ARRAY[1..8] OF INT;    // 因果掩码
END_VAR
VAR_OUTPUT
    aSupp      : ARRAY[1..8] OF BOOL;   // 是否被抑制
    nSuppCount : INT;                   // 被抑制条数
    nActiveCnt : INT;                   // 原始报警条数
    bConfigErr : BOOL;                  // 掩码越界
END_VAR
VAR
    i : INT;
    k : INT;
    p : INT;
    nBit : INT;
    j : INT;
    nRoot : INT;
END_VAR

// 段 1｜预置
nSuppCount := 0;
nActiveCnt := 0;
bConfigErr := FALSE;
FOR i := 1 TO 8 DO
    aSupp[i] := FALSE;
    IF aActive[i] THEN
        nActiveCnt := nActiveCnt + 1;
    END_IF;
    IF (aEdge[i] < 0) OR (aEdge[i] > 255) THEN
        bConfigErr := TRUE;
    END_IF;
END_FOR;
IF bConfigErr THEN
    RETURN;                             // 配置错不改写任何状态
END_IF;

// 段 2｜两轮传播
FOR p := 1 TO 2 DO
    FOR i := 1 TO 8 DO
        IF (aActive[i] AND (p = 1)) OR (aSupp[i] AND (p = 2)) THEN
            nRoot := aEdge[i];
            FOR k := 1 TO 8 DO
                nBit := 1;
                FOR j := 1 TO k - 1 DO
                    nBit := nBit * 2;
                END_FOR;
                IF ((nRoot / nBit) MOD 2) = 1 THEN
                    IF k <> i THEN
                        aSupp[k] := TRUE;
                    END_IF;
                END_IF;
            END_FOR;
        END_IF;
    END_FOR;
END_FOR;

// 段 3｜统计
FOR i := 1 TO 8 DO
    IF aSupp[i] THEN
        nSuppCount := nSuppCount + 1;
    END_IF;
END_FOR;
END_FUNCTION_BLOCK
