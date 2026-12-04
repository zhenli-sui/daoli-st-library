(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmSuppressCycleDetect
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·抑制配置校验
 * 功能 (Function)       :
 *   抑制关系图的环路检测：A 抑制 B、B 又抑制 A 时，两条报警会互相屏蔽，
 *   现场表现为"这条报警从来不出现"。这类配置错误在运行期完全静默，必须在
 *   加载配置时用传递闭包查自反性拦下来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 9.3 节
 *                         （suppression 配置一致性）与图论环路判定（Warshall）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数位掩码
 * 接口约定 (Contract)   : aEdge[i] bit k = 1 表示 i 抑制 k
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aEdge[1..8] : 抑制出边掩码 [0..255]
// 输出:
//   bCycle : 存在环 ；nCycleNode : 首个发现自反的节点
//   bSelfLoop : 存在 i→i 自抑制（最典型的配置笔误）
// 计算口径 / formula: Warshall 后检查对角线，并单独看原始自环
// 调用示例 / usage:
//   bOk := FC_DL_AlarmSuppressCycleDetect(aEdge := aE, bCycle => bCy,
//           nCycleNode => nN, bSelfLoop => bSelf);
// 扫描周期 / 配置加载期一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmSuppressCycleDetect : BOOL
VAR_INPUT
    aEdge : ARRAY[1..8] OF INT;
END_VAR
VAR_OUTPUT
    bCycle     : BOOL;
    nCycleNode : INT;
    bSelfLoop  : BOOL;
    nEdgeCount : INT;
END_VAR
VAR
    aC : ARRAY[1..8] OF INT;
    i : INT;
    k : INT;
    j : INT;
    nBit : INT;
    nBitI : INT;
END_VAR

// 段 1｜预置
bCycle := FALSE;
nCycleNode := 0;
bSelfLoop := FALSE;
nEdgeCount := 0;
FOR i := 1 TO 8 DO
    aC[i] := 0;
END_FOR;

// 段 2｜入参校验与边计数
FOR i := 1 TO 8 DO
    IF (aEdge[i] < 0) OR (aEdge[i] > 255) THEN
        FC_DL_AlarmSuppressCycleDetect := FALSE;
        RETURN;
    END_IF;
    aC[i] := aEdge[i];
    FOR j := 1 TO 8 DO
        nBit := 1;
        FOR k := 1 TO j - 1 DO
            nBit := nBit * 2;
        END_FOR;
        IF ((aEdge[i] / nBit) MOD 2) = 1 THEN
            nEdgeCount := nEdgeCount + 1;
            IF j = i THEN
                bSelfLoop := TRUE;
                IF nCycleNode = 0 THEN
                    nCycleNode := i;
                END_IF;
            END_IF;
        END_IF;
    END_FOR;
END_FOR;

// 段 3｜Warshall
FOR k := 1 TO 8 DO
    nBit := 1;
    FOR j := 1 TO k - 1 DO
        nBit := nBit * 2;
    END_FOR;
    FOR i := 1 TO 8 DO
        IF ((aC[i] / nBit) MOD 2) = 1 THEN
            aC[i] := aC[i] OR aC[k];
        END_IF;
    END_FOR;
END_FOR;

// 段 4｜对角线判环
FOR i := 1 TO 8 DO
    nBitI := 1;
    FOR j := 1 TO i - 1 DO
        nBitI := nBitI * 2;
    END_FOR;
    IF ((aC[i] / nBitI) MOD 2) = 1 THEN
        bCycle := TRUE;
        IF nCycleNode = 0 THEN
            nCycleNode := i;
        END_IF;
    END_IF;
END_FOR;
FC_DL_AlarmSuppressCycleDetect := TRUE;
END_FUNCTION
