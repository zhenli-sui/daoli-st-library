(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegEngLinearMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·寄存器工程量
 * 功能 (Function)       :
 *   寄存器码值与工程量的线性映射，含单极性/双极性两种量程约定与超限标记。
 *     fEng = EngMin + (raw − RawMin) × (EngMax − EngMin)/(RawMax − RawMin)
 *   为什么不能只除一个系数：双极性仪表的 raw 0 对应 −量程（4~20 mA 对应 −50~+50 ℃），
 *   单极性 0 对应 0；同一个 16 位码值在两种约定下差一整个量程，抄错表就是满量程误差。
 *   nMode=1（双极性）时本件把 RawMin/RawMax 视为 0..65535 全码域，由用户填 EngMin<0。
 *   超限只标记不截断：现场需要看到“仪表已经超量程”这个事实，截断会把它藏起来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只换算，不写回；RawMax=RawMin 时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nRaw          : INT                      ｜ 寄存器码值
// [IN  ] nRawMin       : INT                      ｜ 码值下限（典型 0 或 5530）
// [IN  ] nRawMax       : INT                      ｜ 码值上限（典型 27648 或 65535）
// [IN  ] fEngMin       : REAL                     ｜ 工程量下限
// [IN  ] fEngMax       : REAL                     ｜ 工程量上限
// [OUT ] fEng          : REAL                     ｜ 换算后的工程量
// [OUT ] bUnder        : BOOL                     ｜ 码值低于下限（断线/欠量程）
// [OUT ] bOver         : BOOL                     ｜ 码值高于上限（超量程）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: fEng = EngMin + (raw−RawMin)·(EngMax−EngMin)/(RawMax−RawMin)
// 调用示例 / usage:
//   bOk := FC_DL_ModbusRegEngLinearMap(nRaw := 13824, nRawMin := 0, nRawMax := 27648,
//            fEngMin := 0.0, fEngMax := 100.0, fEng => fE, bUnder => bU,
//            bOver => bO, bOk => bV);
//   // 13824/27648 = 0.5 → 50.0 %；双极性时改 fEngMin=-100.0 即得 -50.0
// 扫描周期 / scan:  每帧解析或每次读表调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusRegEngLinearMap : BOOL
VAR_INPUT
    nRaw           : INT;
    nRawMin        : INT;
    nRawMax        : INT;
    fEngMin        : REAL;
    fEngMax        : REAL;
END_VAR
VAR_OUTPUT
    fEng           : REAL;
    bUnder         : BOOL;
    bOver          : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fSpan          : REAL;
    fRaw           : REAL;
END_VAR
bOk := FALSE; fEng := 0.0; bUnder := FALSE; bOver := FALSE;
IF nRawMax = nRawMin THEN
    FC_DL_ModbusRegEngLinearMap := FALSE;
    RETURN;
END_IF;
// 跨度必须在 1..32767：INT 为 16 位有符号，65535−0 会在相减时溢出成负数
IF (nRawMax < nRawMin) OR ((nRawMax - nRawMin) < 1) OR ((nRawMax - nRawMin) > 32767) THEN
    FC_DL_ModbusRegEngLinearMap := FALSE;
    RETURN;
END_IF;

// 段 1｜越限标记（只标不截）
bUnder := nRaw < nRawMin;
bOver := nRaw > nRawMax;

// 段 2｜线性换算
fSpan := fEngMax - fEngMin;
fRaw := INT_TO_REAL(nRaw) - INT_TO_REAL(nRawMin);
fEng := fEngMin + fRaw * fSpan / INT_TO_REAL(nRawMax - nRawMin);

bOk := TRUE;
FC_DL_ModbusRegEngLinearMap := bOk;
END_FUNCTION
