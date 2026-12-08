(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EndatPositionFrameLenCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·EnDat·位置帧
 * 功能 (Function)       :
 *   EnDat 2.2 位置帧位宽与传输时间。
 *     bits = start(2) + data + CRC(5) + stop(1)
 *     t[µs] = bits × 1000 / f_clock[kHz]
 *   为什么必须核算传输时间：EnDat 时钟 8 MHz 下 40 位帧占 5 µs，
 *   若编码器更新周期只有 10 µs，主轴 3000 r/min 时每帧间转角已达 1.8°，
 *   高速换向会取到跨扇区的旧位置，表现为换向抖动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : data 为单圈/多圈数据位；时钟频率取编码器实际值
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iDataBits      : INT                      ｜ 数据位宽（8..48）
// [IN  ] fClockKhz      : REAL                     ｜ 时钟频率 kHz（100..16000）
// [OUT ] iFrameBits     : INT                      ｜ 整帧位宽
// [OUT ] fFrameUs       : REAL                     ｜ 整帧传输时间 µs
// [OUT ] bOk            : BOOL                     ｜ 参数合法
// [LOC ] iD             : INT                      ｜ 限幅位宽
// 计算口径 / formula:
//   bits = 2 + data + 5 + 1；t = bits×1000/clock_kHz
// 调用示例 / usage:
//   r := FC_DL_EndatPositionFrameLenCalc(iDataBits := 32, fClockKhz := 8000.0, iFrameBits => 40,
//                fFrameUs => 5.0, bOk => TRUE);
//   // 32 位数据、8 MHz → 40 位帧、5.0 µs → iFrameBits=40；fFrameUs=5.0；bOk=TRUE
// 扫描周期 / scan:  事件触发（配置编码器时）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EndatPositionFrameLenCalc : BOOL
VAR_INPUT
    iDataBits      : INT                       ;  // 数据位宽（8..48） / data bits
    fClockKhz      : REAL                      ;  // 时钟频率 kHz（100..16000） / clock frequency
END_VAR
VAR_OUTPUT
    iFrameBits     : INT                       ;  // 整帧位宽 / frame bits
    fFrameUs       : REAL                      ;  // 整帧传输时间 µs / frame time
    bOk            : BOOL                      ;  // 参数合法 / valid
END_VAR
VAR
    iD             : INT                       ;  // 限幅位宽 / clamped bits
END_VAR
VAR CONSTANT
    OVH_BITS                  : INT      := 8                ;  // 起始2+CRC5+停止1 / overhead bits
END_VAR
iD := iDataBits;
IF iD < 0 THEN iD := 0; END_IF;

bOk := (iD >= 8) AND (iD <= 48) AND (fClockKhz > 0.0);
iFrameBits := 0;
fFrameUs := 0.0;

IF bOk THEN
    iFrameBits := 8 + iD;
    fFrameUs := INT_TO_REAL(iFrameBits) * 1000.0 / fClockKhz;
END_IF;

FC_DL_EndatPositionFrameLenCalc := bOk;
END_FUNCTION
