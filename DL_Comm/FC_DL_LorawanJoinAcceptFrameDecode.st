(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LorawanJoinAcceptFrameDecode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·LoRaWAN·入网帧
 * 功能 (Function)       :
 *   LoRaWAN 1.0.x JoinAccept 帧结构校验。
 *     帧长 17 字节（无 CFList）或 33 字节（含 16 字节 CFList）；
 *     字段偏移：MHDR(1) + AppNonce(3) + NetID(3) + DevAddr(4) + DLSettings(1) + RxDelay(1) + MIC(4)。
 *   为什么必须先验长度再解密：JoinAccept 用 AppKey 解密后长度不变，
 *   长度错位的帧解密出来仍是"合法"字节流，会写出错误的 DevAddr，
 *   此后所有上行都被网络服务器丢弃且无任何错误回报。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 入参为解密后的明文长度；只校验结构，不做 AES
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iFrameLen      : INT                      ｜ 解密后帧长（0..64）
// [OUT ] bValid         : BOOL                     ｜ 结构合法
// [OUT ] iPayloadOffset : INT                      ｜ 载荷起始偏移
// [OUT ] iMicOffset     : INT                      ｜ MIC 偏移
// [OUT ] bHasCfList     : BOOL                     ｜ 含 CFList
// [LOC ] iL             : INT                      ｜ 限幅长度
// 计算口径 / formula:
//   valid = (len=17) OR (len=33)；micOffset = len−4
// 调用示例 / usage:
//   r := FC_DL_LorawanJoinAcceptFrameDecode(iFrameLen := 17, bValid => TRUE, iPayloadOffset => 1,
//                iMicOffset => 13, bHasCfList => FALSE);
//   // 17 字节 → 合法、载荷偏移 1、MIC 偏移 13、无 CFList → bValid=TRUE；iPayloadOffset=1；iMicOffset=13；bHasCfList=FALSE
// 扫描周期 / scan:  事件触发（收到 JoinAccept 时）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LorawanJoinAcceptFrameDecode : BOOL
VAR_INPUT
    iFrameLen      : INT                       ;  // 解密后帧长（0..64） / frame length
END_VAR
VAR_OUTPUT
    bValid         : BOOL                      ;  // 结构合法 / valid
    iPayloadOffset : INT                       ;  // 载荷起始偏移 / payload offset
    iMicOffset     : INT                       ;  // MIC 偏移 / MIC offset
    bHasCfList     : BOOL                      ;  // 含 CFList / has CFList
END_VAR
VAR
    iL             : INT                       ;  // 限幅长度 / clamped length
END_VAR
VAR CONSTANT
    LEN_NO_CF                 : INT      := 17               ;  // 无 CFList 帧长 / len without CFList
    LEN_CF                    : INT      := 33               ;  // 含 CFList 帧长 / len with CFList
    MIC_LEN                   : INT      := 4                ;  // MIC 字节 / MIC bytes
END_VAR
iL := iFrameLen;
IF iL < 0 THEN iL := 0; END_IF;

bHasCfList := (iL = 33);
bValid := (iL = 17) OR (iL = 33);

iPayloadOffset := 0;
iMicOffset := 0;
IF bValid THEN
    iPayloadOffset := 1;
    iMicOffset := iL - 4;
END_IF;

FC_DL_LorawanJoinAcceptFrameDecode := bValid;
END_FUNCTION
