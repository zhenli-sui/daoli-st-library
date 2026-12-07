(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusBitfieldStatus
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   状态位域展开：16 位状态字按位拆到 BOOL 数组，并统计保留位（未定义位）是否为 1。
 *   保留位为 1 说明固件版本不匹配——按旧版位定义解析会把"新功能的告警"读成正常。
 * 溯源 (Origin)         : 道莅自研 · 依据 SunSpec Modbus 规范 第 7 节 Bitfield16 与厂商状态位定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 输入 16 位状态字；输出位数组与保留位计数
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nWord    状态字
//   nDefMask 已定义位掩码（按设备型号给定）
//   bIs32    0=按 16 位处理，非 0 表示 32 位（高字另给）
// 计算口径 / formula:
//   位 i = word >> i AND 1
//   保留位计数 = popcount(word AND (NOT def_mask))
//   保留位 >0 → 判固件/定义不一致，调用方应禁止用位值做联锁
// 调用示例 / usage:
//   nRes := FC_DL_SunSpecModbusBitfieldStatus(nWord := 16#0403, nDefMask := 16#0FFF,
//           bIs32 := FALSE, abBit => aBits, nReserved => nRes);
// 扫描周期 / 按需（每次状态刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusBitfieldStatus : INT
VAR_INPUT
    nWord    : INT;   // 状态字
    nDefMask : INT;   // 已定义位掩码
    bIs32    : BOOL;  // 32 位标志（保留）
END_VAR
VAR_OUTPUT
    abBit      : ARRAY[0..15] OF BOOL;  // 逐位结果
    nReserved  : INT;                   // 保留位中为 1 的个数
    bDefMismatch : BOOL;                // TRUE = 有保留位为 1
END_VAR
VAR
    i    : INT;
    nW   : DINT;
    nM   : DINT;
    nP   : DINT;
    nCnt : INT;
    bW   : BOOL;
    bM   : BOOL;
END_VAR

// 段 1｜预置（负数按 16 位无符号解释，掩掉符号扩展）
nCnt := 0;
nW := nWord;
IF nW < 0 THEN
    nW := nW + 65536;
END_IF;
nM := nDefMask;
IF nM < 0 THEN
    nM := nM + 65536;
END_IF;

// 段 2｜逐位取（用除法+取模替代位运算，避开 ANY_BIT 泛型类型限制）
nP := 1;
FOR i := 0 TO 15 DO
    bW := ((nW / nP) MOD 2) <> 0;
    bM := ((nM / nP) MOD 2) <> 0;
    abBit[i] := bW;
    IF bW AND (NOT bM) THEN
        nCnt := nCnt + 1;
    END_IF;
    nP := nP * 2;
END_FOR;

// 段 3｜结论
nReserved := nCnt;
bDefMismatch := (nCnt > 0);
FC_DL_SunSpecModbusBitfieldStatus := nCnt;
END_FUNCTION
