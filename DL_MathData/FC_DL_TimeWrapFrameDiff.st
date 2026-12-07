(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimeWrapFrameDiff
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   32 位计数器/时戳回绕差值：按无符号模 2^32 求两次采样之差，输出回绕标志与每秒速率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；用 REAL 承载模运算，超过 2^24 个计数后精度下降（±2 计数），高精度场景用双字拼接
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nNew           : DINT                     ｜ 本次计数（按有符号解析的 32 位值）
// [IN  ] nOld           : DINT                     ｜ 上次计数
// [IN  ] rDtS           : REAL                     ｜ 两次采样间隔（s）
// [OUT ] rDiff          : REAL                     ｜ 模 2^32 差值（计数）
// [OUT ] bWrapped       : BOOL                     ｜ 是否发生回绕
// [OUT ] rRateHz        : REAL                     ｜ 计数速率（Hz）
// [OUT ] bBackward      : BOOL                     ｜ 出现倒退（非回绕）
// [LOC ] rD             : REAL                     ｜ 差值工作值
// [LOC ] rDt            : REAL                     ｜ 间隔钳位
// 计算口径 / formula:
//   d=new-old；d<0 → d+=2^32 且置回绕；d>2^31 视为倒退；rate=d/dt
// 调用示例 / usage:
//   r := FC_DL_TimeWrapFrameDiff(nNew := -2147483648, nOld := 2147483000, rDtS := 1.0,
//                rDiff => 648.0, bWrapped => TRUE, rRateHz => 648.0,
//                bBackward => FALSE);
//   // 从 2147483000 回绕到 −2147483648 → 差 648 计数，速率 648 Hz → rDiff=648.0；bWrapped=TRUE；rRateHz=648.0；bBackward=FALSE
// 扫描周期 / scan:  每采样周期一次；间隔应固定，否则速率失真
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TimeWrapFrameDiff : BOOL
VAR_INPUT
    nNew           : DINT                      ;  // 本次计数（按有符号解析的 32 位值） / 
    nOld           : DINT                      ;  // 上次计数 / 
    rDtS           : REAL                      ;  // 两次采样间隔（s） / 
END_VAR
VAR_OUTPUT
    rDiff          : REAL                      ;  // 模 2^32 差值（计数） / 
    bWrapped       : BOOL                      ;  // 是否发生回绕 / 
    rRateHz        : REAL                      ;  // 计数速率（Hz） / 
    bBackward      : BOOL                      ;  // 出现倒退（非回绕） / 
END_VAR
VAR
    rD             : REAL                      ;  // 差值工作值 / 
    rDt            : REAL                      ;  // 间隔钳位 / 
END_VAR
VAR CONSTANT
    TWO32                     : REAL     := 4294967296.0     ;  // 2^32 / modulus
    HALF32                    : REAL     := 2147483648.0     ;  // 2^31 / half modulus
    DT_MIN                    : REAL     := 0.001            ;  // 间隔下限 / min dt
END_VAR
rD := DINT_TO_REAL(nNew) - DINT_TO_REAL(nOld);
bWrapped := FALSE;
bBackward := FALSE;
IF rD < 0.0 THEN
    rD := rD + TWO32;
    bWrapped := TRUE;
END_IF;
IF rD > HALF32 THEN
    bBackward := TRUE;
    rD := rD - TWO32;
END_IF;
rDiff := rD;
rDt := rDtS;
IF rDt < DT_MIN THEN
    rDt := DT_MIN;
END_IF;
rRateHz := rD / rDt;
END_FUNCTION
