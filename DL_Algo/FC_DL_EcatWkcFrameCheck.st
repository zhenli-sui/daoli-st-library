(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcatWkcFrameCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   EtherCAT 工作计数器（WKC）增量校验。
 *     每个被正确处理的从站使 WKC 加 1（逻辑寻址按从站计，读+写各加 1 取决于命令码）。
 *     主站按"本数据报应得的增量"与实际增量比对：
 *       actual < expected → 有从站未响应（断链、掉电、状态机未到 OP、FMMU 未配）；
 *       actual > expected → 有从站被重复寻址（地址规划重叠）。
 *     为什么不能只看"WKC > 0"：多站拓扑里掉 1 个站时 WKC 仍大于 0，只看非零会漏判，
 *     且漏判表现为"数据是旧值"，比直接通信中断更难查。
 *     本件只做算术判读，不做重发决策。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 期望/实际增量 0..65535；从站数 1..200
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wExpectInc     : WORD                   ｜ 本数据报期望增量
// [IN  ] wActualInc     : WORD                   ｜ 实际读回增量
// [IN  ] nSlaveCount    : INT                    ｜ 本数据报寻址的从站数
// [OUT ] bMatch         : BOOL                   ｜ 增量相等
// [OUT ] bLost          : BOOL                   ｜ 有从站未响应
// [OUT ] bExtra         : BOOL                   ｜ 存在重复寻址
// [OUT ] nDeficit       : INT                    ｜ 缺失增量（负数为多余）
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: deficit = expect − actual ；match = deficit = 0
// 调用示例 / usage:
//   bV := FC_DL_EcatWkcFrameCheck(wExpectInc := 4, wActualInc := 3, nSlaveCount := 4,
//             bMatch => bM, bLost => bL, bExtra => bE, nDeficit => nD, bOk => bOk);
//     // 缺 1：4 个站里 1 个未响应，bLost = TRUE
// 扫描周期 / scan:  每个数据报收帧后一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EcatWkcFrameCheck : BOOL
VAR_INPUT
    wExpectInc     : WORD                  ;  // 本数据报期望增量 / Expected increment for this datagram
    wActualInc     : WORD                  ;  // 实际读回增量 / Actual increment read back
    nSlaveCount    : INT                   ;  // 本数据报寻址的从站数 / Slaves addressed by this datagram
END_VAR
VAR_OUTPUT
    bMatch         : BOOL                  ;  // 增量相等 / Increments match
    bLost          : BOOL                  ;  // 有从站未响应 / Some slave did not respond
    bExtra         : BOOL                  ;  // 存在重复寻址 / Duplicate addressing detected
    nDeficit       : INT                   ;  // 缺失增量（负数为多余） / Missing increment, negative when surplus
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_WKC_SLAVE_MAX     : INT        := 200           ;  // 从站数上限 / Slave count upper bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_EcatWkcFrameCheck := FALSE;
bOk := FALSE; bMatch := FALSE; bLost := FALSE; bExtra := FALSE;
nDeficit := 0;

(* 段 1：全域闸 *)
IF (nSlaveCount < 1) OR (nSlaveCount > DL_WKC_SLAVE_MAX) THEN RETURN; END_IF;   // 从站数越界 / Slave count out of range

(* 段 2：差值判读（WORD 无符号，先转 INT 再相减） *)
nDeficit := WORD_TO_INT(wExpectInc) - WORD_TO_INT(wActualInc);                  // 缺失增量 / Missing increment
bMatch := nDeficit = 0;                                                        // 恰好相等 / Exact match
bLost := nDeficit > 0;                                                         // 少于期望 / Fewer than expected
bExtra := nDeficit < 0;                                                        // 多于期望 / More than expected
bOk := TRUE;
FC_DL_EcatWkcFrameCheck := bOk;

END_FUNCTION
