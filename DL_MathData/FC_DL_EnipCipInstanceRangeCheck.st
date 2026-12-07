(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipInstanceRangeCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   实例号 / 属性号合法性校验，对应 EPATH 段类型的三条硬规则：
 *     ① 实例 0 只能出现在**类级服务**（Get_Attribute_All / Get_Attribute_List 中的
 *        类属性）里；对实例 0 做 Get_Attribute_Single 在多数设备上返回 0x08
 *        (Service not supported) 或 0x05 (Path destination unknown)，语义含混。
 *     ② 0xFFFF 是通配实例号，仅用于 Class 3 连接与部分显式报文，不得出现在
 *        单一属性路径的末段（否则对端按"实例不存在"处理）。
 *     ③ 属性号 0 表示"取该实例全部属性"，与 Get_Attribute_All(0x01) 等价，
 *        但与 Get_Attribute_Single 组合时是非法的。
 *   本件把这些组合判死，避免"报文组得出来、设备就是不回"的排查黑洞。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-3.5 节
 *                         （EPATH 段类型与通配规则）、第 3-5.1 节（实例/属性语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : nService 为本件关注的服务码子集（0x01/0x0E/0x10/0x03/0x4C）；
 *                         其他服务码按"不做实例级校验"处理，返回 bValid=TRUE 且 bServiceChecked=FALSE。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nService : INT ｜ 服务码（0x01 GetAttrAll / 0x0E GetAttrSingle / 0x10 SetAttrSingle）
// [IN ] nInst    : INT ｜ 实例号 0..65535
// [IN ] nAttr    : INT ｜ 属性号 0..65535（单属性服务时必须非 0）
// [OUT] bValid   : BOOL｜ 组合合法
// [OUT] bClassLevel : BOOL｜ 是否为类级访问（实例 0）
// [OUT] bWildcard : BOOL｜ 使用通配实例 0xFFFF
// [OUT] nReason  : INT ｜ 0=合法 1=实例0不允许该服务 2=通配不得用于单属性 3=属性0非法 4=号越界
// [OUT] bServiceChecked : BOOL｜ 本件是否对该服务做了实例级校验
// 计算口径 / formula: 见头注三条规则
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipInstanceRangeCheck(nService := 16#0E, nInst := 0, nAttr := 1,
//            bValid => bV, bClassLevel => bCL, bWildcard => bW, nReason => nR, bServiceChecked => bSC);
//   // 0x0E + 实例 0 → nR=1，bValid=FALSE（应改用 0x01 取类属性）
// 扫描周期 / scan:  构路径段前调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipInstanceRangeCheck : BOOL
VAR_INPUT
    nService : INT;
    nInst    : INT;
    nAttr    : INT;
END_VAR
VAR_OUTPUT
    bValid          : BOOL;
    bClassLevel     : BOOL;
    bWildcard       : BOOL;
    nReason         : INT;
    bServiceChecked : BOOL;
END_VAR

bValid := FALSE; bClassLevel := FALSE; bWildcard := FALSE; nReason := 0; bServiceChecked := FALSE;

// 段 1｜数值越界（16 位域）
IF (nInst < 0) OR (nInst > 65535) OR (nAttr < 0) OR (nAttr > 65535) THEN
    nReason := 4;
    FC_DL_EnipCipInstanceRangeCheck := FALSE;
    RETURN;
END_IF;

bClassLevel := (nInst = 0);
bWildcard := (nInst = 65535);

// 段 2｜只对本件覆盖的服务做校验；其余原样放行并标记未校验
IF (nService = 16#01) THEN
    bServiceChecked := TRUE;
    // Get_Attribute_All：实例 0 合法（类属性），属性号应为 0 但设备普遍忽略
    bValid := TRUE;
    IF bWildcard THEN
        bValid := FALSE;
        nReason := 2;
    END_IF;
ELSIF (nService = 16#0E) OR (nService = 16#10) THEN
    bServiceChecked := TRUE;
    IF nInst = 0 THEN
        bValid := FALSE;
        nReason := 1;
    ELSIF bWildcard THEN
        bValid := FALSE;
        nReason := 2;
    ELSIF nAttr = 0 THEN
        bValid := FALSE;
        nReason := 3;
    ELSE
        bValid := TRUE;
    END_IF;
ELSE
    // 其他服务（0x03 GetAttrList / 0x4C GetAttrAllByClass 等）不做实例级判定
    bValid := TRUE;
END_IF;

FC_DL_EnipCipInstanceRangeCheck := bValid;
END_FUNCTION
