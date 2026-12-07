(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipClassIdResolve
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   CIP 类 ID 解析：给一个类号，回答"它是什么类、实例号合法范围是多少、
 *   是否标准类、是否允许无连接访问"。
 *   标准类：0x01 Identity / 0x02 Message Router / 0x03 DeviceNet / 0x04 Assembly /
 *   0x05 Connection / 0x06 Connection Manager / 0x07 Register / 0x08 Discrete Input /
 *   0x09 Discrete Output / 0x0A Analog Input / 0x0B Analog Output / 0x0C Position Sensor /
 *   0x0D Position Controller / 0x0E ... 0x2B（CIP 标准表）；0x64..0xC7 厂商自定义；
 *   0xF0..0xFF 保留（出现即组态错）。
 *   为什么要把"允许无连接访问"单列：0x06 Connection Manager 与 0x02 Message Router
 *   必须支持 UCMM，其余类通常只能走已建立连接；用错通道会在 Forward Open 之前就失败，
 *   现场表现为"连不上但对端没日志"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 5 章
 *                         （Class ID 分配）、第 3-4 节（无连接报文与 Message Router）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 只做语义解析，不做任何 I/O；对未知类号返回 bKnown=FALSE
 *                         并保留原类号，调用方不得据此构造路径。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nClassId   : INT ｜ 类号 0..65535
// [OUT] nClassName : INT ｜ 类别码 1=标识 2=路由 3=DeviceNet 4=装配 5=连接 6=连接管理
//                          7=寄存器 8=离散输入 9=离散输出 10=模拟输入 11=模拟输出
//                          12=位置传感器 13=位置控制器 99=厂商 0=未知
// [OUT] bStandard  : BOOL｜ 是否 CIP 标准类（0x01..0x2B）
// [OUT] bVendor    : BOOL｜ 是否厂商自定义（0x64..0xC7）
// [OUT] bReserved  : BOOL｜ 是否保留区（0xF0..0xFF）
// [OUT] bUcmmOk    : BOOL｜ 允许无连接（UCMM）访问
// [OUT] bKnown     : BOOL｜ 类号可识别
// 计算口径 / formula: 见头注类号表
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipClassIdResolve(nClassId := 16#06, nClassName => nCn,
//            bStandard => bStd, bVendor => bV, bReserved => bR, bUcmmOk => bU, bKnown => bK);
//   // 0x06 → 连接管理，标准类，bUcmmOk=TRUE（必须先开连接才能 Forward Open 之外的服务）
// 扫描周期 / scan:  构帧前调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipClassIdResolve : BOOL
VAR_INPUT
    nClassId : INT;
END_VAR
VAR_OUTPUT
    nClassName : INT;
    bStandard  : BOOL;
    bVendor    : BOOL;
    bReserved  : BOOL;
    bUcmmOk    : BOOL;
    bKnown     : BOOL;
END_VAR

nClassName := 0; bStandard := FALSE; bVendor := FALSE; bReserved := FALSE;
bUcmmOk := FALSE; bKnown := FALSE;

// 段 1｜负值/越界：CIP 类号为 16 位无符号，负值说明调用方传来的是字节错位
IF (nClassId < 0) OR (nClassId > 65535) THEN
    FC_DL_EnipCipClassIdResolve := FALSE;
    RETURN;
END_IF;

// 段 2｜标准类逐段判定（用 CASE 保证每个号只落一次，避免区间重叠）
CASE nClassId OF
    16#01: nClassName := 1;
    16#02: nClassName := 2;
    16#03: nClassName := 3;
    16#04: nClassName := 4;
    16#05: nClassName := 5;
    16#06: nClassName := 6;
    16#07: nClassName := 7;
    16#08: nClassName := 8;
    16#09: nClassName := 9;
    16#0A: nClassName := 10;
    16#0B: nClassName := 11;
    16#0C: nClassName := 12;
    16#0D: nClassName := 13;
    ELSE
        nClassName := 0;
END_CASE;

// 段 3｜标准类区间 0x01..0x2B（含 0x0E..0x2B 的 CIP 扩展类）
IF (nClassId >= 16#01) AND (nClassId <= 16#2B) THEN
    bStandard := TRUE;
    bKnown := TRUE;
    IF nClassName = 0 THEN
        nClassName := 20;               // 其他标准类统一码 20，不再细分
    END_IF;
END_IF;

// 段 4｜厂商自定义 0x64..0xC7
IF (nClassId >= 16#64) AND (nClassId <= 16#C7) THEN
    bVendor := TRUE;
    bKnown := TRUE;
    nClassName := 99;
END_IF;

// 段 5｜保留区 0xF0..0xFF：不可用于组态
IF (nClassId >= 16#F0) THEN
    bReserved := TRUE;
    bKnown := FALSE;
    nClassName := 0;
END_IF;

// 段 6｜UCMM 许可：Message Router(0x02) 与 Connection Manager(0x06) 必须支持
IF (nClassId = 16#02) OR (nClassId = 16#06) THEN
    bUcmmOk := TRUE;
END_IF;

FC_DL_EnipCipClassIdResolve := bKnown;
END_FUNCTION
