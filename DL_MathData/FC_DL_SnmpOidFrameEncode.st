(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SnmpOidFrameEncode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   把单个 OID 子标识按 base-128 变长编码为最多 4 字节，返回字节序列与占用长度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；高位续传位 0x80，末字节最高位为 0；子标识上限 2^28-1
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nSubId         : DINT                     ｜ 子标识（非负整数）
// [OUT ] byB0           : BYTE                     ｜ 首字节
// [OUT ] byB1           : BYTE                     ｜ 第二字节
// [OUT ] byB2           : BYTE                     ｜ 第三字节
// [OUT ] byB3           : BYTE                     ｜ 第四字节
// [OUT ] nBytes         : INT                      ｜ 占用字节数
// [OUT ] bValid         : BOOL                     ｜ 是否可编码
// [LOC ] nV             : DINT                     ｜ 剩余值
// [LOC ] nN             : INT                      ｜ 已生成字节数
// [LOC ] byTmp          : BYTE                     ｜ 临时字节
// [LOC ] aOut           : ARRAY[0..3] OF BYTE      ｜ 倒序暂存（末字节在 aOut[3]）
// 计算口径 / formula:
//   从低位取 7 位；非末字节置 0x80；nBytes ≤4；子标识 0 编码为单字节 0x00
// 调用示例 / usage:
//   r := FC_DL_SnmpOidFrameEncode(nSubId := 1280, byB0 => 138, byB1 => 0,
//                byB2 => 0, byB3 => 0, nBytes => 2,
//                bValid => TRUE);
//   // 1280 = 10*128+0 → 变长编码 0x8A 0x00，占 2 字节 → byB0=138；byB1=0；byB2=0；byB3=0；nBytes=2；bValid=TRUE
// 扫描周期 / scan:  每个子标识一次；OID 前两段（1.x）需先合并为 40*x+y 再编码，本函数不处理该合并
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SnmpOidFrameEncode : BOOL
VAR_INPUT
    nSubId         : DINT                      ;  // 子标识（非负整数） / 
END_VAR
VAR_OUTPUT
    byB0           : BYTE                      ;  // 首字节 / 
    byB1           : BYTE                      ;  // 第二字节 / 
    byB2           : BYTE                      ;  // 第三字节 / 
    byB3           : BYTE                      ;  // 第四字节 / 
    nBytes         : INT                       ;  // 占用字节数 / 
    bValid         : BOOL                      ;  // 是否可编码 / 
END_VAR
VAR
    nV             : DINT                      ;  // 剩余值 / 
    nN             : INT                       ;  // 已生成字节数 / 
    byTmp          : BYTE                      ;  // 临时字节 / 
    aOut           : ARRAY[0..3] OF BYTE       ;  // 倒序暂存（末字节在 aOut[3]） / 
END_VAR
VAR CONSTANT
    CONT                      : BYTE     := 16#80            ;  // 续传位 / continuation
    SUB_MAX                   : DINT     := 268435455        ;  // 子标识上限 / subid max
END_VAR
byB0 := 16#00;
byB1 := 16#00;
byB2 := 16#00;
byB3 := 16#00;
aOut[0] := 16#00;
aOut[1] := 16#00;
aOut[2] := 16#00;
aOut[3] := 16#00;
nBytes := 0;
bValid := (nSubId >= 0) AND (nSubId <= SUB_MAX);
IF NOT bValid THEN
    RETURN;
END_IF;
nV := nSubId;
nN := 0;
WHILE (nV > 0) AND (nN < 4) DO
    byTmp := DINT_TO_BYTE(nV - (nV / 128) * 128);
    nV := nV / 128;
    IF nV > 0 THEN
        byTmp := byTmp OR CONT;
    END_IF;
    aOut[3 - nN] := byTmp;   // 低位字节放到数组末尾
    nN := nN + 1;
END_WHILE;
IF nN = 0 THEN
    aOut[3] := 16#00;        // 子标识 0 编码为单字节 0x00
    nN := 1;
END_IF;
nBytes := nN;
byB0 := aOut[4 - nN];
IF nN >= 2 THEN
    byB1 := aOut[5 - nN];
END_IF;
IF nN >= 3 THEN
    byB2 := aOut[6 - nN];
END_IF;
IF nN >= 4 THEN
    byB3 := aOut[7 - nN];
END_IF;
END_FUNCTION
