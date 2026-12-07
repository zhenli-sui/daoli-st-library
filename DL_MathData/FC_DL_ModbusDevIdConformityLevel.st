(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusDevIdConformityLevel
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 设备识别
 * 功能 (Function)       :
 *   解释「读设备识别码」的一致性等级字节，回答"这台从站愿意给我多少信息、
 *   是否支持按对象单独访问"。
 *   取值：0x01 基本（仅 0x00..0x02 三件）｜0x02 常规（0x00..0x05）｜
 *         0x03 扩展（0x00..0x7F）｜0x81/0x82/0x83 为同级别 + 支持单个对象访问。
 *   工程意义：等级决定轮询策略——基本级必须一帧读全（无单个对象读），
 *   扩展级可以按需只读 0x00，省一个来回；等级写 0x03 而对象表断在 0x02
 *   的从站是常见的"文档抄错"，必须按实际对象数收敛而不是按声明等级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.21 节（Conformity Level 定义与 bit7 语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL/BYTE
 * 接口约定 (Contract)   : 只解读声明，不校验对象表（对象表由 DevIdObjectParse 负责）
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nLevel    : INT ｜ 一致性等级原始字节 0..255
// [OUT] bIndividual : BOOL｜ bit7=1，支持按单个对象 ID 读取（不必整包）
// [OUT] nTier     : INT ｜ 1=基本 2=常规 3=扩展 0=非法
// [OUT] nMaxObjId : INT ｜ 该等级承诺可提供的最大对象 ID（2/5/127）
// [OUT] bDeclared : BOOL｜ 是否为规范定义值（含 0x81..0x83）
// [OUT] bWarn     : BOOL｜ 声明等级为低但 bit7 置位（规范未定义 0x84 以上组合）
// 计算口径 / formula: nBase = nLevel AND 16#7F；bIndividual = (nLevel AND 16#80) <> 0
// 调用示例 / usage:
//   bOk := FC_DL_ModbusDevIdConformityLevel(nLevel := 16#83, bIndividual => bInd,
//            nTier => nT, nMaxObjId => nMax, bDeclared => bD, bWarn => bW);
//   // 0x83 → 扩展级 + 单对象访问，最多对象 ID 0x7F
// 扫描周期 / scan:  解析首帧时调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusDevIdConformityLevel : BOOL
VAR_INPUT
    nLevel      : INT;
END_VAR
VAR_OUTPUT
    bIndividual : BOOL;
    nTier       : INT;
    nMaxObjId   : INT;
    bDeclared   : BOOL;
    bWarn       : BOOL;
END_VAR
VAR
    nBase : INT;
END_VAR

bIndividual := FALSE;
nTier       := 0;
nMaxObjId   := 0;
bDeclared   := FALSE;
bWarn       := FALSE;

// 段 1｜输入范围收敛：字节量 0..255，越界直接判非法，不做取模
IF (nLevel < 0) OR (nLevel > 255) THEN
    FC_DL_ModbusDevIdConformityLevel := FALSE;
    RETURN;
END_IF;

nBase       := nLevel;
bIndividual := FALSE;
IF nLevel >= 128 THEN
    bIndividual := TRUE;
    nBase := nLevel - 128;
END_IF;

// 段 2｜等级映射：只认 1/2/3，其余（含 0 与 4 以上）一律非法
CASE nBase OF
    1:
        nTier     := 1;
        nMaxObjId := 2;
        bDeclared := TRUE;
    2:
        nTier     := 2;
        nMaxObjId := 5;
        bDeclared := TRUE;
    3:
        nTier     := 3;
        nMaxObjId := 127;
        bDeclared := TRUE;
ELSE
    nTier     := 0;
    nMaxObjId := 0;
    bDeclared := FALSE;
    bWarn     := TRUE;
END_CASE;

// 段 3｜bit7 只在 1/2/3 上有定义：0x84 之类属未定义组合，仍按 base 解释但报警
IF (nBase > 3) AND bIndividual THEN
    bWarn := TRUE;
END_IF;

FC_DL_ModbusDevIdConformityLevel := bDeclared;
END_FUNCTION
