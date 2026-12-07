(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ObdFrameDtcDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   OBD-II 故障码（DTC）两字节解码为五字符码（SAE J2012）：
 *      高字节高 2 位=系统（00=P 动力,01=C 底盘,10=B 车身,11=U 网络）；
 *      第 3~4 位（高字节低 4 位的高 2 位）=第一位数字 0~3；
 *      余下 3 个十六进制位由"高字节低 4 位 × 256 + 低字节"给出。
 *      常见错误是按"高字节 × 256 + 低字节"整体算，得到 P1133 而不是 P0133——
 *      首字母与第一位数字被混进了数值，整张故障码字典都对不上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 高/低字节 0~255；输出系统码 0=P 1=C 2=B 3=U、数值部分、完整码值
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nDtcHi           : INT                        ｜ DTC 高字节 0~255
// [IN  ] nDtcLo           : INT                        ｜ DTC 低字节 0~255
// [OUT ] iSystem          : INT                        ｜ 0=P 1=C 2=B 3=U
// [OUT ] nDtcBody         : INT                        ｜ 数值部分（十六进制意义）
// [OUT ] nFirstDigit      : INT                        ｜ 第一位数字 0~3
// [OUT ] bValid           : BOOL                       ｜ 非零有效码
// 计算口径 / formula: sys=hi DIV 64；body=(hi MOD 64)·256+lo；码 = 字母+body 四位十六进制
// 调用示例 / usage:
//   bOk := FC_DL_ObdFrameDtcDecode(nDtcHi := 16#01, nDtcLo := 16#33, iSystem => iS,
//           nDtcBody => nB, nFirstDigit => nFd);
//   // 期望输出: iSystem=0(P) nDtcBody=307 nFirstDigit=0 → P0133
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ObdFrameDtcDecode : BOOL
VAR_INPUT
    nDtcHi           : INT                       ;  // DTC 高字节 0~255 / DTC high byte
    nDtcLo           : INT                       ;  // DTC 低字节 0~255 / DTC low byte
END_VAR
VAR_OUTPUT
    iSystem          : INT                       ;  // 0=P 1=C 2=B 3=U / System letter code
    nDtcBody         : INT                       ;  // 数值部分（十六进制意义） / Numeric part
    nFirstDigit      : INT                       ;  // 第一位数字 0~3 / First digit
    bValid           : BOOL                      ;  // 非零有效码 / Valid non-zero code
END_VAR

IF (nDtcHi < 0) OR (nDtcHi > 255) OR (nDtcLo < 0) OR (nDtcLo > 255) THEN
    iSystem := 0; nDtcBody := 0; nFirstDigit := 0; bValid := FALSE;
    FC_DL_ObdFrameDtcDecode := FALSE;
    RETURN;
END_IF;

iSystem := nDtcHi / 64;                       // 整数除：高 2 位
nFirstDigit := (nDtcHi MOD 64) / 16;          // 第 3~4 位
nDtcBody := (nDtcHi MOD 64) * 256 + nDtcLo;

bValid := nDtcBody > 0;
IF nDtcBody = 0 THEN
    nFirstDigit := 0;
    iSystem := 0;
END_IF;

FC_DL_ObdFrameDtcDecode := bValid;

END_FUNCTION
