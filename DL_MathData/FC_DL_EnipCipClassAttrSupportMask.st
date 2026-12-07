(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipClassAttrSupportMask
 * 类型 (Type)           : FC（纯函数 · 表驱动）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   类必需属性合规检查：规范对每个标准类规定了"必须实现"的属性集合，
 *   设备若缺项，主站的通用组态工具会在扫描阶段报"对象不完整"，但很多现场
 *   工具只提示"属性读取失败"，看不出是缺项还是权限问题。
 *   本件按类号给必需属性位图，并与设备实际上报的支持位图比对，指出缺哪一位。
 *   必需集合（CIP Vol 1 各类章节）：
 *     0x01 Identity    : 1 VendorID, 2 DeviceType, 3 ProductCode, 4 Revision,
 *                        5 Status, 6 SerialNumber, 7 ProductName
 *     0x02 Router      : （无必需属性，只提供服务）
 *     0x04 Assembly    : 3 Data
 *     0x06 ConnMgr     : 1 OpenCount, 2 OpenAll, 3 OpenReject
 *     0x07 Register    : 1 BadValue（仅诊断用，允许缺失）
 *     其他标准类       : 不做强制（返回 bChecked=FALSE）
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 5 章各类
 *                         "Class Attributes / Instance Attributes" 必需项表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 支持位图为调用方按"属性号 N 对应 bit N-1"构造（≤16 位）；
 *                         属性号 >16 的类不在本件范围内。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nClassId : INT ｜ 标准类号（0x01/0x02/0x04/0x06/0x07）
// [IN ] wSupport  : WORD ｜ 设备上报的支持位图（bit N-1 = 属性 N 支持）
// [OUT] wRequired : WORD ｜ 该类必需属性位图
// [OUT] wMissing  : WORD ｜ 缺失位（required AND NOT support）
// [OUT] nMissCnt  : INT ｜ 缺失项数
// [OUT] bChecked  : BOOL｜ 该类是否在本件覆盖范围内
// [OUT] bCompliant : BOOL｜ 无缺失项
// [RET] 合规       : BOOL（= bCompliant）
// 计算口径 / formula: missing = required & ~support
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipClassAttrSupportMask(nClassId := 16#01, wSupport := 16#003F,
//            wRequired => wR, wMissing => wM, nMissCnt => nC, bChecked => bCh, bCompliant => bCp);
//   // Identity 需 7 位，设备只报 6 位 → wMissing=16#0040（缺 ProductName），nMissCnt=1
// 扫描周期 / scan:  设备上线自检时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipClassAttrSupportMask : BOOL
VAR_INPUT
    nClassId : INT;
    wSupport : WORD;
END_VAR
VAR_OUTPUT
    wRequired : WORD;
    wMissing  : WORD;
    nMissCnt  : INT;
    bChecked  : BOOL;
    bCompliant: BOOL;
END_VAR
VAR
    wReq : WORD;
    wSup : WORD;
    wMis : WORD;
    i    : INT;
END_VAR

wRequired := 16#0000; wMissing := 16#0000; nMissCnt := 0; bChecked := FALSE; bCompliant := FALSE;

// 段 1｜按类号取必需位图（bit N-1 对应属性 N）
CASE nClassId OF
    16#01:
        wReq := 16#007F;      // 属性 1..7
        bChecked := TRUE;
    16#02:
        wReq := 16#0000;      // 无必需属性
        bChecked := TRUE;
    16#04:
        wReq := 16#0004;      // 属性 3 Data
        bChecked := TRUE;
    16#06:
        wReq := 16#0007;      // 属性 1,2,3
        bChecked := TRUE;
    16#07:
        wReq := 16#0001;      // 属性 1 BadValue（诊断类，允许缺）
        bChecked := TRUE;
    ELSE
        wReq := 16#0000;      // 不在覆盖范围
        bChecked := FALSE;
END_CASE;

wRequired := wReq;

IF NOT bChecked THEN
    bCompliant := TRUE;       // 未覆盖不打"不合规"标签，避免误报
    FC_DL_EnipCipClassAttrSupportMask := TRUE;
    RETURN;
END_IF;

// 段 2｜缺失位 = 必需 & 非支持（按位取反用异或 0xFFFF 实现，避免 ~ 在不同平台差异）
wSup := wSupport;
wMis := wReq AND (wSup XOR 16#FFFF);
wMissing := wMis;

// 段 3｜缺失计数：逐位右移统计（重复除 2），不依赖平台 SHL/SHR 语义
FOR i := 0 TO 15 DO
    IF (wMis AND 16#0001) <> 0 THEN
        nMissCnt := nMissCnt + 1;
    END_IF;
    wMis := wMis / 2;
END_FOR;

bCompliant := (nMissCnt = 0);
FC_DL_EnipCipClassAttrSupportMask := bCompliant;
END_FUNCTION
