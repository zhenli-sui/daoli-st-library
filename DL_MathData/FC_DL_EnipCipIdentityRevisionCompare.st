(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipIdentityRevisionCompare
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   设备修订版本兼容判定。CIP Identity 的 Revision 是 16 位，高字节 major、
 *   低字节 minor。工程约定（ODVA 推荐 + 多数厂商 EDS 声明）：
 *     major 不同 → **不兼容**，任何参数映射都不成立；
 *     major 相同、minor 更高 → 前向兼容，旧主站可读，但新增属性可能读不到；
 *     major 相同、minor 更低 → 主站用了新属性，须降级组态或整定参数。
 *   现场最常见的错误是拿整个 16 位值比大小（"3.10 > 3.9"），
 *   因为十进制看成 310 > 39 —— 本件按字节拆开比较，杜绝这种误判。
 *   同时给出"是否需要重新下载 EDS"的建议：major 变化时必须重新导入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 5-3 节
 *                         （Identity Revision 语义）、EDS 规范第 6.3 节（版本兼容声明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 输入为**设备实际修订**与**主站期望修订**两个原始 16 位值，
 *                         字节序由调用方保证（CIP 线上为小端，读入后已还原为数值）。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] wDevRev  : WORD｜ 设备修订（高字节 major、低字节 minor）
// [IN ] wNeedRev : WORD｜ 主站/组态期望修订
// [OUT] bCompatible : BOOL｜ major 一致（可通信）
// [OUT] bNewer     : BOOL｜ 设备 major 相同且 minor 更高
// [OUT] bOlder     : BOOL｜ 设备 major 相同且 minor 更低
// [OUT] bMajorDiff : BOOL｜ major 不同（必须重导 EDS 并复核参数映射）
// [OUT] nDevMajor  : INT ｜ 设备 major
// [OUT] nDevMinor  : INT ｜ 设备 minor
// [OUT] nNeedMajor : INT ｜ 期望 major
// [OUT] nNeedMinor : INT ｜ 期望 minor
// [RET] 兼容        : BOOL（= bCompatible）
// 计算口径 / formula: major = rev/256；minor = rev MOD 256（不做位运算，跨平台一致）
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipIdentityRevisionCompare(wDevRev := 16#030A, wNeedRev := 16#0309,
//            bCompatible => bCp, bNewer => bNW, bOlder => bOL, bMajorDiff => bMD,
//            nDevMajor => nM1, nDevMinor => nN1, nNeedMajor => nM2, nNeedMinor => nN2);
//   // 3.10 vs 3.9 → major 均为 3，minor 10 > 9 → bNewer=TRUE（若按整数比会误判为 310>39，方向偶然相同；
//   // 而 2.255 与 3.1 用整数比会得出 511<769 的"设备更旧"，实际 major 不同 → 不兼容）
// 扫描周期 / scan:  设备上线/换件后调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipIdentityRevisionCompare : BOOL
VAR_INPUT
    wDevRev  : WORD;
    wNeedRev : WORD;
END_VAR
VAR_OUTPUT
    bCompatible : BOOL;
    bNewer      : BOOL;
    bOlder      : BOOL;
    bMajorDiff  : BOOL;
    nDevMajor   : INT;
    nDevMinor   : INT;
    nNeedMajor  : INT;
    nNeedMinor  : INT;
END_VAR
VAR
    nD : INT;
    nN : INT;
END_VAR

bCompatible := FALSE; bNewer := FALSE; bOlder := FALSE; bMajorDiff := FALSE;
nDevMajor := 0; nDevMinor := 0; nNeedMajor := 0; nNeedMinor := 0;

// 段 1｜拆字节（WORD→INT 用标准转换函数，不用构造式写法）
nD := WORD_TO_INT(wDevRev);
nN := WORD_TO_INT(wNeedRev);

IF (nD < 0) OR (nN < 0) THEN
    FC_DL_EnipCipIdentityRevisionCompare := FALSE;
    RETURN;
END_IF;

nDevMajor := nD / 256;
nDevMinor := nD MOD 256;
nNeedMajor := nN / 256;
nNeedMinor := nN MOD 256;

// 段 2｜major 比较：不等即不兼容（minor 再高也救不回来）
IF nDevMajor <> nNeedMajor THEN
    bMajorDiff := TRUE;
    bCompatible := FALSE;
    FC_DL_EnipCipIdentityRevisionCompare := FALSE;
    RETURN;
END_IF;

bCompatible := TRUE;

// 段 3｜minor 方向
IF nDevMinor > nNeedMinor THEN
    bNewer := TRUE;
ELSIF nDevMinor < nNeedMinor THEN
    bOlder := TRUE;
END_IF;

FC_DL_EnipCipIdentityRevisionCompare := bCompatible;
END_FUNCTION
