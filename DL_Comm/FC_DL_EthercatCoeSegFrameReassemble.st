(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatCoeSegFrameReassemble
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·EtherCAT·CoE 分段
 * 功能 (Function)       :
 *   CoE 分段传输（SDO Segmented）重组进度判定。
 *     complete = (seg_index ≥ seg_total−1) AND (NOT more)
 *     expect_len = seg_total × seg_payload
 *   为什么必须校验"段号与 more 位一致"：主站丢一帧后 more 仍为 1，
 *   只按段号判完会提前提交半个对象，写入的伺服参数是错的。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 段号从 0 计；payload 固定 7 字节（CoE 段最大）
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iSegIndex      : INT                      ｜ 当前段号（0..1000）
// [IN  ] iSegTotal      : INT                      ｜ 总段数（1..1000）
// [IN  ] iPayloadLen    : INT                      ｜ 每段字节（1..7）
// [IN  ] bMore          : BOOL                     ｜ 后续还有段
// [OUT ] bComplete      : BOOL                     ｜ 重组完成
// [OUT ] iExpectLen     : INT                      ｜ 期望总字节
// [OUT ] bSeqOk         : BOOL                     ｜ 段号合法
// [LOC ] iLast          : INT                      ｜ 末段号
// 计算口径 / formula:
//   complete = (idx ≥ total−1) AND NOT more；expect = total×payload
// 调用示例 / usage:
//   r := FC_DL_EthercatCoeSegFrameReassemble(iSegIndex := 3, iSegTotal := 8, iPayloadLen := 7,
//                bMore := TRUE, bComplete => FALSE, iExpectLen => 56,
//                bSeqOk => TRUE);
//   // 第 3/8 段、more=1 → 未完成，期望 56 字节 → bComplete=FALSE；iExpectLen=56；bSeqOk=TRUE
// 扫描周期 / scan:  事件触发（每收到一帧 SDO 段）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatCoeSegFrameReassemble : BOOL
VAR_INPUT
    iSegIndex      : INT                       ;  // 当前段号（0..1000） / segment index
    iSegTotal      : INT                       ;  // 总段数（1..1000） / segment total
    iPayloadLen    : INT                       ;  // 每段字节（1..7） / payload bytes
    bMore          : BOOL                      ;  // 后续还有段 / more follows
END_VAR
VAR_OUTPUT
    bComplete      : BOOL                      ;  // 重组完成 / complete
    iExpectLen     : INT                       ;  // 期望总字节 / expected length
    bSeqOk         : BOOL                      ;  // 段号合法 / sequence ok
END_VAR
VAR
    iLast          : INT                       ;  // 末段号 / last index
END_VAR
VAR CONSTANT
    R159_VER                  : INT      := 1                ;  // 版本占位 / version
END_VAR
bSeqOk := (iSegTotal >= 1) AND (iSegIndex >= 0) AND (iSegIndex < iSegTotal);
bComplete := FALSE;
iExpectLen := 0;

IF bSeqOk THEN
    iLast := iSegTotal - 1;
    iExpectLen := iSegTotal * iPayloadLen;
    bComplete := (iSegIndex >= iLast) AND (NOT bMore);
END_IF;

FC_DL_EthercatCoeSegFrameReassemble := bComplete;
END_FUNCTION
