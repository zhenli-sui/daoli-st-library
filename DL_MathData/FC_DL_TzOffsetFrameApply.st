(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TzOffsetFrameApply
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   把 UTC 时分秒应用带半小时的时区偏移，输出本地时分秒、跨日指示与本地日数偏移。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；偏移以 15 min 为单位传入（+32 = +8:00），规避半小时区的浮点误差
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nUtcH          : INT                      ｜ UTC 时
// [IN  ] nUtcM          : INT                      ｜ UTC 分
// [IN  ] nUtcS          : INT                      ｜ UTC 秒
// [IN  ] nQuarterOffset : INT                      ｜ 偏移（15 min 单位）
// [OUT ] nLocalH        : INT                      ｜ 本地时
// [OUT ] nLocalM        : INT                      ｜ 本地分
// [OUT ] nLocalS        : INT                      ｜ 本地秒
// [OUT ] nDayShift      : INT                      ｜ 跨日：+1 次日 / -1 前日
// [OUT ] bValid         : BOOL                     ｜ 输入是否合法
// [LOC ] nSec           : DINT                     ｜ 日内秒
// [LOC ] nShift         : DINT                     ｜ 偏移秒
// [LOC ] nDay           : DINT                     ｜ 日数
// 计算口径 / formula:
//   sod=3600h+60m+s+900*q；day=floor(sod/86400)；sod-=day*86400
// 调用示例 / usage:
//   r := FC_DL_TzOffsetFrameApply(nUtcH := 20, nUtcM := 22, nUtcS := 3,
//                nQuarterOffset := 32, nLocalH => 4, nLocalM => 22,
//                nLocalS => 3, nDayShift => 1, bValid => TRUE);
//   // UTC 20:22:03 偏移 +8:00 → 次日 04:22:03 → nLocalH=4；nLocalM=22；nLocalS=3；nDayShift=1；bValid=TRUE
// 扫描周期 / scan:  每次格式化时间串前一次；跨日标志用于日期加减
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TzOffsetFrameApply : BOOL
VAR_INPUT
    nUtcH          : INT                       ;  // UTC 时 / 
    nUtcM          : INT                       ;  // UTC 分 / 
    nUtcS          : INT                       ;  // UTC 秒 / 
    nQuarterOffset : INT                       ;  // 偏移（15 min 单位） / 
END_VAR
VAR_OUTPUT
    nLocalH        : INT                       ;  // 本地时 / 
    nLocalM        : INT                       ;  // 本地分 / 
    nLocalS        : INT                       ;  // 本地秒 / 
    nDayShift      : INT                       ;  // 跨日：+1 次日 / -1 前日 / 
    bValid         : BOOL                      ;  // 输入是否合法 / 
END_VAR
VAR
    nSec           : DINT                      ;  // 日内秒 / 
    nShift         : DINT                      ;  // 偏移秒 / 
    nDay           : DINT                      ;  // 日数 / 
END_VAR
VAR CONSTANT
    DAY_SEC                   : DINT     := 86400            ;  // 每日秒 / seconds per day
    Q_SEC                     : DINT     := 900              ;  // 每单位秒数 / quarter seconds
END_VAR
bValid := (nUtcH >= 0) AND (nUtcH < 24) AND (nUtcM >= 0) AND (nUtcM < 60)
          AND (nUtcS >= 0) AND (nUtcS < 60);
IF NOT bValid THEN
    nLocalH := 0;
    nLocalM := 0;
    nLocalS := 0;
    nDayShift := 0;
    RETURN;
END_IF;
nSec := 3600 * INT_TO_DINT(nUtcH) + 60 * INT_TO_DINT(nUtcM) + INT_TO_DINT(nUtcS);
nShift := Q_SEC * INT_TO_DINT(nQuarterOffset);
nSec := nSec + nShift;
nDay := nSec / DAY_SEC;
IF nSec < 0 THEN
    nDay := nDay - 1;
END_IF;
nDayShift := DINT_TO_INT(nDay);
nSec := nSec - DAY_SEC * nDay;
nLocalH := DINT_TO_INT(nSec / 3600);
nLocalM := DINT_TO_INT((nSec - (nSec / 3600) * 3600) / 60);
nLocalS := DINT_TO_INT(nSec - (nSec / 60) * 60);
END_FUNCTION
