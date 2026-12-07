(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipAttrIdRangeCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   CIP 属性 ID 分区判定。分区规则（CIP Vol 1 第 3-3.6 节）：
 *     1..99     标准属性（由该类在规范中定义）
 *     100..199  可选属性（规范允许但设备可不实现）
 *     200..32767 厂商自定义（实现自由，跨厂商不可假定含义）
 *     32768..65535 保留（不得使用）
 *   判据只做分区，不判断"该类是否真的定义了某号属性"——那需要类级属性表，
 *   由 ClassAttrSupportMask 负责。两件配合使用才是完整校验。
 *   现场价值：把 200+ 的厂商属性当标准属性读，是跨品牌替换时最常见的隐性故障，
 *   症状是"数值能读到但含义完全不对"（例如把厂商自定义的"内部温度"当成
 *   "标定状态"）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-3.6 节
 *                         （Attribute ID 分配与厂商扩展区）、EDS 规范附录 A
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 属性号为 16 位无符号；负值代表调用方解析错误，直接判死。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nAttr     : INT ｜ 属性号 0..65535
// [IN ] bClassLevel : BOOL｜ 是否类级访问（类级属性同样适用分区，但 0 号在类级合法）
// [OUT] bValid    : BOOL｜ 分区内可用于读写
// [OUT] nZone     : INT ｜ 0=非法 1=标准 2=可选 3=厂商 4=保留
// [OUT] bVendor   : BOOL｜ 是否厂商自定义区
// [OUT] bPortable : BOOL｜ 是否可跨厂商移植（标准/可选区为 TRUE）
// [OUT] nNote     : INT ｜ 0=无 1=属性0类级合法 2=属性0实例级非法 3=保留区
// 计算口径 / formula: 见头注分区表
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipAttrIdRangeCheck(nAttr := 205, bClassLevel := FALSE,
//            bValid => bV, nZone => nZ, bVendor => bVen, bPortable => bP, nNote => nN);
//   // 205 → 厂商区，nZone=3，bPortable=FALSE（跨品牌替换时不得沿用该号含义）
// 扫描周期 / scan:  构路径/解析应答时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipAttrIdRangeCheck : BOOL
VAR_INPUT
    nAttr       : INT;
    bClassLevel : BOOL;
END_VAR
VAR_OUTPUT
    bValid   : BOOL;
    nZone    : INT;
    bVendor  : BOOL;
    bPortable: BOOL;
    nNote    : INT;
END_VAR

bValid := FALSE; nZone := 0; bVendor := FALSE; bPortable := FALSE; nNote := 0;

// 段 1｜16 位域校验
IF (nAttr < 0) OR (nAttr > 65535) THEN
    FC_DL_EnipCipAttrIdRangeCheck := FALSE;
    RETURN;
END_IF;

// 段 2｜属性 0：类级合法（等价于 Get_Attribute_All），实例级非法
IF nAttr = 0 THEN
    IF bClassLevel THEN
        bValid := TRUE;
        nZone := 1;
        bPortable := TRUE;
        nNote := 1;
    ELSE
        nNote := 2;
    END_IF;
    FC_DL_EnipCipAttrIdRangeCheck := bValid;
    RETURN;
END_IF;

// 段 3｜分区判定
IF nAttr <= 99 THEN
    nZone := 1;
    bValid := TRUE;
    bPortable := TRUE;
ELSIF nAttr <= 199 THEN
    nZone := 2;
    bValid := TRUE;
    bPortable := TRUE;
ELSIF nAttr <= 32767 THEN
    nZone := 3;
    bValid := TRUE;
    bVendor := TRUE;
    bPortable := FALSE;
ELSE
    nZone := 4;
    bValid := FALSE;
    nNote := 3;
END_IF;

FC_DL_EnipCipAttrIdRangeCheck := bValid;
END_FUNCTION
