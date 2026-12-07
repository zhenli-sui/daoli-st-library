(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcatLogicalAddrFrameCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   EtherCAT FMMU 逻辑地址映射范围与位长一致性校核。
 *     映射写成"起始地址+起始位 → 结束地址+结束位"，实际位长需按跨字节公式换算：
 *       同地址： bits = endBit − startBit + 1
 *       跨地址： bits = (endAddr − startAddr − 1)×8 + (8 − startBit) + (endBit + 1)
 *     最容易错的是跨地址情形，漏掉中间整字节会导致位长少算 8 的整数倍，
 *     表现为"过程数据整体错位一个字节"，且只在跨字节映射的从站上出现。
 *     本件只校验映射自洽，不读硬件 FMMU 寄存器。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 起止地址 32 位无符号且 start ≤ end；起止位 0..7；位长 1..8192
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] udLogStart     : UDINT                  ｜ 逻辑起始地址
// [IN  ] udLogEnd       : UDINT                  ｜ 逻辑结束地址
// [IN  ] nStartBit      : INT                    ｜ 起始位 0..7
// [IN  ] nEndBit        : INT                    ｜ 结束位 0..7
// [IN  ] nLenBits       : INT                    ｜ 声明的映射位长
// [OUT ] nCalcBits      : INT                    ｜ 按公式换算的位长
// [OUT ] bConsistent    : BOOL                   ｜ 换算位长与声明一致
// [OUT ] bOrderOk       : BOOL                   ｜ 起止顺序与位序合法
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: same addr: e−s+1 ；cross: (e−s−1)×8 + (8−s) + (e+1)
// 调用示例 / usage:
//   bV := FC_DL_EcatLogicalAddrFrameCheck(udLogStart := 16#1000, udLogEnd := 16#1003,
//             nStartBit := 3, nEndBit := 6, nLenBits := 28,
//             nCalcBits => nB, bConsistent => bC, bOrderOk => bO, bOk => bOk);
//     // 跨 4 字节：2×8 + 5 + 7 = 28 位，与声明一致
// 扫描周期 / scan:  配置下发后与每次拓扑变更后校核；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EcatLogicalAddrFrameCheck : BOOL
VAR_INPUT
    udLogStart     : UDINT                 ;  // 逻辑起始地址 / Logical start address
    udLogEnd       : UDINT                 ;  // 逻辑结束地址 / Logical end address
    nStartBit      : INT                   ;  // 起始位 0..7 / Start bit within the byte
    nEndBit        : INT                   ;  // 结束位 0..7 / End bit within the byte
    nLenBits       : INT                   ;  // 声明的映射位长 / Declared mapping length in bits
END_VAR
VAR_OUTPUT
    nCalcBits      : INT                   ;  // 按公式换算的位长 / Length computed from the address range
    bConsistent    : BOOL                  ;  // 换算位长与声明一致 / Computed length matches the declared one
    bOrderOk       : BOOL                  ;  // 起止顺序与位序合法 / Address and bit order are legal
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_FMMU_SPAN_MAX     : UDINT      := 8192          ;  // 允许的最大地址跨度 / Maximum address span
    DL_BYTE_BITS         : INT        := 8             ;  // 每字节位数 / Bits per byte
END_VAR

(* 段 0：出口预置 *)
FC_DL_EcatLogicalAddrFrameCheck := FALSE;
bOk := FALSE; bConsistent := FALSE; bOrderOk := FALSE;
nCalcBits := 0;

(* 段 1：全域闸 *)
IF (nStartBit < 0) OR (nStartBit > 7) THEN RETURN; END_IF;             // 起始位越界 / Start bit out of range
IF (nEndBit < 0) OR (nEndBit > 7) THEN RETURN; END_IF;                // 结束位越界 / End bit out of range
IF (nLenBits < 1) OR (nLenBits > 8192) THEN RETURN; END_IF;           // 位长越界 / Length out of range
IF udLogStart > udLogEnd THEN
    RETURN;                                                            // 起止倒置不受理 / Reversed range rejected
END_IF;
IF (udLogEnd - udLogStart) > DL_FMMU_SPAN_MAX THEN RETURN; END_IF;     // 跨度过大 / Span too large

(* 段 2：位长换算 *)
IF udLogStart = udLogEnd THEN
    nCalcBits := nEndBit - nStartBit + 1;                              // 同字节 / Same byte
    IF nCalcBits < 1 THEN
        bOrderOk := FALSE;                                             // 位序倒置 / Bit order reversed
        FC_DL_EcatLogicalAddrFrameCheck := FALSE;
        RETURN;
    END_IF;
ELSE
    nCalcBits := (UDINT_TO_INT(udLogEnd - udLogStart) - 1) * DL_BYTE_BITS
                 + (DL_BYTE_BITS - nStartBit) + (nEndBit + 1);         // 跨字节 / Cross byte
END_IF;
bOrderOk := TRUE;                                                      // 顺序合法 / Order legal
bConsistent := nCalcBits = nLenBits;                                   // 与声明比对 / Compare with declared
bOk := TRUE;
FC_DL_EcatLogicalAddrFrameCheck := bOk;

END_FUNCTION
