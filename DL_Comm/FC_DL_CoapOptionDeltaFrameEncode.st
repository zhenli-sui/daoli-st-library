(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoapOptionDeltaFrameEncode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·CoAP·选项编码
 * 功能 (Function)       :
 *   CoAP 选项 Delta 的扩展编码（RFC 7252 §3.1）。
 *     delta < 13        → nibble = delta，扩展 0 字节
 *     13 ≤ delta < 269  → nibble = 13，扩展 1 字节，值 = delta − 13
 *     delta ≥ 269       → nibble = 14，扩展 2 字节，值 = delta − 269
 *   为什么不能直接把 delta 塞进 nibble：nibble 只有 4 位（0~15），
 *   15 是"载荷标记"，误用会让解析端把选项区当载荷，整包丢弃。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 只编码 Delta；Length 用同一规则另行编码
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iDelta         : INT                      ｜ 选项 Delta（0..65804）
// [IN  ] iLen           : INT                      ｜ 选项长度（0..1024）
// [OUT ] iNibbleHi      : INT                      ｜ Delta 半字节
// [OUT ] iExtBytes      : INT                      ｜ 扩展字节数
// [OUT ] iExtValue      : INT                      ｜ 扩展字段值
// [OUT ] bValid         : BOOL                     ｜ 在可编码范围
// [LOC ] iD             : INT                      ｜ 限幅 Delta
// 计算口径 / formula:
//   13/14 为扩展标记；ext = delta−13（1 字节）或 delta−269（2 字节）
// 调用示例 / usage:
//   r := FC_DL_CoapOptionDeltaFrameEncode(iDelta := 20, iLen := 4, iNibbleHi => 13,
//                iExtBytes => 1, iExtValue => 7, bValid => TRUE);
//   // Delta 20 → 半字节 13、扩展 1 字节、值 7 → iNibbleHi=13；iExtBytes=1；iExtValue=7；bValid=TRUE
// 扫描周期 / scan:  事件触发（构造 CoAP 报文时）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CoapOptionDeltaFrameEncode : BOOL
VAR_INPUT
    iDelta         : INT                       ;  // 选项 Delta（0..65804） / option delta
    iLen           : INT                       ;  // 选项长度（0..1024） / option length
END_VAR
VAR_OUTPUT
    iNibbleHi      : INT                       ;  // Delta 半字节 / delta nibble
    iExtBytes      : INT                       ;  // 扩展字节数 / extension bytes
    iExtValue      : INT                       ;  // 扩展字段值 / extension value
    bValid         : BOOL                      ;  // 在可编码范围 / encodable
END_VAR
VAR
    iD             : INT                       ;  // 限幅 Delta / clamped delta
END_VAR
VAR CONSTANT
    NIB_EXT1                  : INT      := 13               ;  // 1 字节扩展标记 / one byte ext
    NIB_EXT2                  : INT      := 14               ;  // 2 字节扩展标记 / two byte ext
    MAX_DELTA                 : INT      := 65804            ;  // 可编码上限 / max delta
END_VAR
iD := iDelta;
IF iD < 0 THEN iD := 0; END_IF;

bValid := (iD <= 65804) AND (iLen >= 0) AND (iLen <= 1024);
iNibbleHi := 0;
iExtBytes := 0;
iExtValue := 0;

IF bValid THEN
    IF iD < 13 THEN
        iNibbleHi := iD;
        iExtBytes := 0;
        iExtValue := 0;
    ELSIF iD < 269 THEN
        iNibbleHi := 13;
        iExtBytes := 1;
        iExtValue := iD - 13;
    ELSE
        iNibbleHi := 14;
        iExtBytes := 2;
        iExtValue := iD - 269;
    END_IF;
END_IF;

FC_DL_CoapOptionDeltaFrameEncode := bValid;
END_FUNCTION
