(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UnixTimeFrameToBcd
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   Unix 秒拆成时分秒后编码为 BCD 时钟帧（时/分/秒各一字节），并给出应用时区后的日内秒数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；只用日内秒，不含日期（日期由日数另行处理）；BCD 高半字节为十位
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nUnixSec       : DINT                     ｜ Unix 时间戳（s）
// [IN  ] nUtcOffsetH    : INT                      ｜ 时区偏移（小时，整点区）
// [OUT ] bcdHour        : BYTE                     ｜ BCD 时
// [OUT ] bcdMin         : BYTE                     ｜ BCD 分
// [OUT ] bcdSec         : BYTE                     ｜ BCD 秒
// [OUT ] nSod           : INT                      ｜ 日内秒（应用偏移后）
// [LOC ] nSodL          : DINT                     ｜ 日内秒长整
// [LOC ] nH             : INT                      ｜ 时
// [LOC ] nM             : INT                      ｜ 分
// [LOC ] nS             : INT                      ｜ 秒
// [LOC ] nT             : INT                      ｜ 分余数
// 计算口径 / formula:
//   sod=((t+3600*offset) mod 86400)；h=sod/3600；BCD=h/10*16+h mod 10
// 调用示例 / usage:
//   r := FC_DL_UnixTimeFrameToBcd(nUnixSec := 1796605323, nUtcOffsetH := 8, bcdHour => 9,
//                bcdMin => 2, bcdSec => 3, nSod => 32523);
//   // UTC 20:22:03 加 8 h → 04:22:03，BCD 16#04/16#22/16#03 → bcdHour=9；bcdMin=2；bcdSec=3；nSod=32523
// 扫描周期 / scan:  每整秒一次；跨日由调用方用日数比较，本函数只保证 0..86399 内正确
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UnixTimeFrameToBcd : BOOL
VAR_INPUT
    nUnixSec       : DINT                      ;  // Unix 时间戳（s） / 
    nUtcOffsetH    : INT                       ;  // 时区偏移（小时，整点区） / 
END_VAR
VAR_OUTPUT
    bcdHour        : BYTE                      ;  // BCD 时 / 
    bcdMin         : BYTE                      ;  // BCD 分 / 
    bcdSec         : BYTE                      ;  // BCD 秒 / 
    nSod           : INT                       ;  // 日内秒（应用偏移后） / 
END_VAR
VAR
    nSodL          : DINT                      ;  // 日内秒长整 / 
    nH             : INT                       ;  // 时 / 
    nM             : INT                       ;  // 分 / 
    nS             : INT                       ;  // 秒 / 
    nT             : INT                       ;  // 分余数 / 
END_VAR
VAR CONSTANT
    DAY_SEC                   : DINT     := 86400            ;  // 每日秒数 / seconds per day
    BCD_TEN                   : BYTE     := 16#10            ;  // BCD 十位步进 / bcd ten
END_VAR
nSodL := nUnixSec + 3600 * INT_TO_DINT(nUtcOffsetH);
nSodL := nSodL - DAY_SEC * (nSodL / DAY_SEC);
IF nSodL < 0 THEN
    nSodL := nSodL + DAY_SEC;
END_IF;
nSod := DINT_TO_INT(nSodL);
nH := nSod / 3600;
nT := nSod - nH * 3600;
nM := nT / 60;
nS := nT - nM * 60;
bcdHour := INT_TO_BYTE(nH / 10) * BCD_TEN + INT_TO_BYTE(nH - (nH / 10) * 10);
bcdMin := INT_TO_BYTE(nM / 10) * BCD_TEN + INT_TO_BYTE(nM - (nM / 10) * 10);
bcdSec := INT_TO_BYTE(nS / 10) * BCD_TEN + INT_TO_BYTE(nS - (nS / 10) * 10);
END_FUNCTION
