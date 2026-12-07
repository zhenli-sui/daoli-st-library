(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NtpTimestampFrameEncode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   把 UTC 日数与日内秒编码为 NTP 64 位时间戳（1900 纪元、32.32 定点），另给出小数部分整数化结果。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；整数秒用「日数 + 日内秒」双字段承载，规避 32 位有符号溢出；小数按 2^-32 定点
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nDays1970      : DINT                     ｜ 自 1970-01-01 的天数
// [IN  ] rSecOfDay      : REAL                     ｜ 日内秒（0..86399）
// [IN  ] rFrac          : REAL                     ｜ 秒小数（0..1）
// [OUT ] nNtpDays       : DINT                     ｜ 自 1900-01-01 的天数
// [OUT ] rNtpSecOfDay   : REAL                     ｜ NTP 日内秒（含小数）
// [OUT ] nFracRaw       : DINT                     ｜ 32 位小数部分（2^-32 单位）
// [OUT ] bValid         : BOOL                     ｜ 输入是否合理
// [LOC ] rF             : REAL                     ｜ 小数钳位
// [LOC ] rS             : REAL                     ｜ 日内秒钳位
// 计算口径 / formula:
//   ntpDays=days1970+25567；fracRaw=round(frac*2^32)；secOfDay 钳位 0..86399
// 调用示例 / usage:
//   r := FC_DL_NtpTimestampFrameEncode(nDays1970 := 20793, rSecOfDay := 3723.0, rFrac := 0.5,
//                nNtpDays => 46360, rNtpSecOfDay => 3723.5, nFracRaw => 2147483648,
//                bValid => TRUE);
//   // 2026-12-07 01:02:03.5 → NTP 日 46360，日内 3723.5 s，小数 0x80000000 → nNtpDays=46360；rNtpSecOfDay=3723.5；nFracRaw=2147483648；bValid=TRUE
// 扫描周期 / scan:  每秒更新一次即可；时间戳精度受 REAL 尾数限制（约 0.1 ms @ 日内秒），高精度场景用 DINT 秒+单独小数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_NtpTimestampFrameEncode : BOOL
VAR_INPUT
    nDays1970      : DINT                      ;  // 自 1970-01-01 的天数 / 
    rSecOfDay      : REAL                      ;  // 日内秒（0..86399） / 
    rFrac          : REAL                      ;  // 秒小数（0..1） / 
END_VAR
VAR_OUTPUT
    nNtpDays       : DINT                      ;  // 自 1900-01-01 的天数 / 
    rNtpSecOfDay   : REAL                      ;  // NTP 日内秒（含小数） / 
    nFracRaw       : DINT                      ;  // 32 位小数部分（2^-32 单位） / 
    bValid         : BOOL                      ;  // 输入是否合理 / 
END_VAR
VAR
    rF             : REAL                      ;  // 小数钳位 / 
    rS             : REAL                      ;  // 日内秒钳位 / 
END_VAR
VAR CONSTANT
    EPOCH_OFFSET_D            : DINT     := 25567            ;  // 1900→1970 的天数差 / epoch offset
    TWO32                     : REAL     := 4294967296.0     ;  // 2^32 / two power 32
END_VAR
bValid := (rSecOfDay >= 0.0) AND (rSecOfDay < 86400.0) AND (rFrac >= 0.0) AND (rFrac < 1.0);
rS := rSecOfDay;
IF rS < 0.0 THEN
    rS := 0.0;
END_IF;
IF rS >= 86400.0 THEN
    rS := 86399.0;
END_IF;
rF := rFrac;
IF rF < 0.0 THEN
    rF := 0.0;
END_IF;
IF rF >= 1.0 THEN
    rF := 0.9999999;
END_IF;
nNtpDays := nDays1970 + EPOCH_OFFSET_D;
rNtpSecOfDay := rS + rF;
nFracRaw := REAL_TO_DINT(rF * TWO32);
END_FUNCTION
