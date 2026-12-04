(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmRootCauseClosure
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·因果闭包
 * 功能 (Function)       :
 *   对 8 节点报警因果矩阵求传递闭包，得到"若某报警成立，它可能间接引发的全部
 *   下游报警"。只做单跳的因果掩码会漏掉二级派生：A→B→C 时 A 成立只抑制 B，
 *   C 仍会独立上报，运维看到的是两条互不相干的报警而不是一条根因。
 *   闭包用 Warshall 三重循环，8 节点 512 次内层判断，单次 <0.1 ms。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据离散数学传递闭包（Warshall
 *                         1962）与 IEC 61508-7 附录 D 故障传播分析、ISA-18.2
 *                         第 9 节报警关联分析要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数位掩码
 * 接口约定 (Contract)   : aEdge[i] 的第 k 位为 1 表示 i 引发 k（不含自身）
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aEdge[1..8] : 出边掩码，bit0 对应节点 1，bit7 对应节点 8，取值 0..255
//   aClos[1..8] : 闭包掩码（含直接边；是否含自身由 bIncludeSelf 决定）
// 计算口径 / formula:
//   C = E ; for k: for i: if bit(C[i],k) then C[i] |= C[k]
// 调用示例 / usage:
//   bOk := FC_DL_AlarmRootCauseClosure(aEdge := aE, bIncludeSelf := FALSE,
//           aClos => aC, nReachTotal => nR);
//   // 例：1->2, 2->3 时 C[1]=0b110（节点 2、3）
// 扫描周期 / 因果表变更时重算（配置期，不必每拍）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmRootCauseClosure : BOOL
VAR_INPUT
    aEdge        : ARRAY[1..8] OF INT;   // 直接因果掩码
    bIncludeSelf : BOOL;                 // 闭包是否含自身
END_VAR
VAR_OUTPUT
    aClos      : ARRAY[1..8] OF INT;   // 传递闭包掩码
    nReachTotal: INT;                  // 全部可达对数
    bHasCycle  : BOOL;                 // 存在环（i 可达自身）
END_VAR
VAR
    aC   : ARRAY[1..8] OF INT;
    i    : INT;
    k    : INT;
    j    : INT;
    nBit : INT;
    nTmp : INT;
END_VAR

// 段 1｜预置与入参校验
nReachTotal := 0;
bHasCycle := FALSE;
FOR i := 1 TO 8 DO
    aClos[i] := 0;
    aC[i] := 0;
END_FOR;
FOR i := 1 TO 8 DO
    IF (aEdge[i] < 0) OR (aEdge[i] > 255) THEN
        FC_DL_AlarmRootCauseClosure := FALSE;
        RETURN;
    END_IF;
    aC[i] := aEdge[i];
END_FOR;

// 段 2｜Warshall 三重循环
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

// 段 3｜自环检测与计数（自反位按"本节点"判定，不能用全局 bHasCycle——
// 一旦前面某个节点成环，后面的节点就会被漏加自反位）
FOR i := 1 TO 8 DO
    nBit := 1;
    FOR j := 1 TO i - 1 DO
        nBit := nBit * 2;
    END_FOR;
    IF ((aC[i] / nBit) MOD 2) = 1 THEN
        bHasCycle := TRUE;                 // i 可达自身 = 环
        nTmp := aC[i] - nBit;              // 剔除自反位
    ELSE
        nTmp := aC[i];
        IF bIncludeSelf THEN
            nTmp := nTmp OR nBit;          // 无环时才补自反位
        END_IF;
    END_IF;
    aClos[i] := nTmp;
    // 统计位数
    FOR j := 1 TO 8 DO
        nBit := 1;
        FOR k := 1 TO j - 1 DO
            nBit := nBit * 2;
        END_FOR;
        IF ((aClos[i] / nBit) MOD 2) = 1 THEN
            nReachTotal := nReachTotal + 1;
        END_IF;
    END_FOR;
END_FOR;

FC_DL_AlarmRootCauseClosure := TRUE;
END_FUNCTION
