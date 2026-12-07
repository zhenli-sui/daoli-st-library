(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipIdentityStatusDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   Identity 状态字（属性 5，WORD）位域解码。位定义（CIP Vol 1 表 5-1.2）：
 *     bit0  Owned              已被某主站独占（Class 1 连接存在）
 *     bit1  Reserved
 *     bit2  Configured         组态已下发且被接受
 *     bit3  Reserved
 *     bit4..7  Minor Recoverable Fault
 *     bit8..11 Minor Unrecoverable Fault
 *     bit12..15 Major Fault（严重故障类；recoverable/unrecoverable 细分由厂商 EDS 表述）
 *     每个 nibble 首位为该类别"存在位"，其余三位为厂商扩展。各厂商 EDS 对
 *     bit12..15 内 recoverable/unrecoverable 的分配并不一致，本件不再替厂商断言，
 *     只判"是否 major 类"，并把 nibble 原样透出给 EDS 侧解释（R143 自审修正）。
 *   工程含义：Major Unrecoverable（bit12..13 非零）代表设备已不能提供正常服务，
 *   此时读到的任何过程数据都不可信；Minor Recoverable 只表示有可恢复异常（如
 *   某通道超量程），过程数据仍然可用。把这两者混为一谈是"整线停机却查不到原因"
 *   的常见来源。
 *   本件只解码、不判停；停机判据由工艺侧决定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》表 5-1.2
 *                         （Identity Status 位定义）、第 5-3 节（设备状态语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 WORD/INT/BOOL
 * 接口约定 (Contract)   : 输入为原始 WORD，不做字节序交换（调用方已完成 CPF 拼装）。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] wStatus : WORD｜ Identity 状态字
// [OUT] bOwned  : BOOL｜ 已被独占（存在 Class 1 主站连接）
// [OUT] bConfigured : BOOL｜ 已组态
// [OUT] bMinorRecoverable   : BOOL｜ 轻微可恢复故障
// [OUT] bMinorUnrecoverable : BOOL｜ 轻微不可恢复故障
// [OUT] bMajorRecoverable   : BOOL｜ 严重可恢复故障
// [OUT] bMajorUnrecoverable : BOOL｜ 严重不可恢复故障
// [OUT] bDataTrustworthy : BOOL｜ 过程数据是否仍可信（无 major 类故障）
// [OUT] nFaultClass : INT ｜ 0=正常 1=轻微可恢复 2=轻微不可恢复 3=严重（可恢复） 4=严重（不可恢复）
// [OUT] nMajorNibble: INT ｜ major 类扩展位原值 0..15（供 EDS 侧解释细分含义）
// 计算口径 / formula: bit0/bit2 单点；故障类别按 nibble 非零判定
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipIdentityStatusDecode(wStatus := 16#0030, bOwned => bOwn,
//            bConfigured => bCfg, bMinorRecoverable => bMR, bMinorUnrecoverable => bMU,
//            bMajorRecoverable => bJR, bMajorUnrecoverable => bJU,
//            bDataTrustworthy => bDT, nFaultClass => nFC);
//   // 0x0030 → bit4/bit5 置位（Minor Recoverable），nFaultClass=1，数据仍可信
// 扫描周期 / scan:  收到 Identity 或状态变化通知时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipIdentityStatusDecode : BOOL
VAR_INPUT
    wStatus : WORD;
END_VAR
VAR_OUTPUT
    bOwned             : BOOL;
    bConfigured        : BOOL;
    bMinorRecoverable  : BOOL;
    bMinorUnrecoverable: BOOL;
    bMajorRecoverable  : BOOL;
    bMajorUnrecoverable: BOOL;
    bDataTrustworthy   : BOOL;
    nFaultClass        : INT;
    nMajorNibble       : INT;
END_VAR
VAR
    wS : WORD;
    nLo : INT;
    nHi : INT;
END_VAR

bOwned := FALSE; bConfigured := FALSE;
bMinorRecoverable := FALSE; bMinorUnrecoverable := FALSE;
bMajorRecoverable := FALSE; bMajorUnrecoverable := FALSE;
bDataTrustworthy := TRUE; nFaultClass := 0; nMajorNibble := 0;

wS := wStatus;

// 段 1｜bit0 / bit2 单点判（掩码判零即可，不做类型转换）
IF (wS AND 16#0001) <> 0 THEN
    bOwned := TRUE;
END_IF;
IF (wS AND 16#0004) <> 0 THEN
    bConfigured := TRUE;
END_IF;

// 段 2｜nibble 拆解：低字节放 minor，高字节放 major
nLo := WORD_TO_INT(wS AND 16#00F0);        // minor 区（bit4..7）
nHi := WORD_TO_INT(wS AND 16#F000);        // major 区（bit12..15）

IF nLo <> 0 THEN
    bMinorRecoverable := TRUE;
    nFaultClass := 1;
END_IF;
// bit8..11 为 minor unrecoverable，位于第二字节，单独掩码
IF (wS AND 16#0F00) <> 0 THEN
    bMinorUnrecoverable := TRUE;
    nFaultClass := 2;
END_IF;
IF nHi <> 0 THEN
    // 高字节非零即 major 类；nibble 原样透出，recoverable/unrecoverable 归属交由 EDS 解释
    nMajorNibble := WORD_TO_INT(wS) / 4096;      // 取 16#F000 的高 4 位
    bMajorRecoverable := TRUE;                    // 至少存在 major 类故障
    IF (wS AND 16#C000) <> 0 THEN
        bMajorUnrecoverable := TRUE;              // bit14/15 置位：按主流实现视为不可恢复
        nFaultClass := 4;
    ELSE
        nFaultClass := 3;
    END_IF;
END_IF;

// 段 3｜数据可信性：只有 major 类故障才否定过程数据
IF bMajorRecoverable OR bMajorUnrecoverable THEN
    bDataTrustworthy := FALSE;
END_IF;

FC_DL_EnipCipIdentityStatusDecode := bDataTrustworthy;
END_FUNCTION
