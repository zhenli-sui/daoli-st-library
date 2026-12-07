(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusAcc32Merge
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   acc32 高低字合并：SunSpec 累加器（电能、发电量）是 32 位无符号，高字在前。
 *   直接 REAL 相加会把高字当小数丢掉 65536 倍，这是并网计量最常见的量级错误。
 * 溯源 (Origin)         : 道莅自研 · 依据 SunSpec Modbus 规范 第 6 节 acc32（高字在前，无符号 32 位）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 两字均为 0~65535（按有符号承载需先掩码）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nHighW  高 16 位字
//   nLowW   低 16 位字
//   rSf     比例因子（工程量 = 合并值 × 10^SF）
// 计算口径 / formula:
//   v = (hi × 65536) + lo（无符号解释，先掩掉符号位）
//   value = v × 10^sf
// 调用示例 / usage:
//   rE := FC_DL_SunSpecModbusAcc32Merge(nHighW := 3, nLowW := 12000, rSf := -3.0);
// 扫描周期 / 按需（每个累加器点解析时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusAcc32Merge : LREAL
VAR_INPUT
    nHighW : INT;   // 高字
    nLowW  : INT;   // 低字
    rSf    : REAL;  // 比例因子
END_VAR
VAR_OUTPUT
    bNa    : BOOL;  // TRUE = 高低字全 0xFFFF，属未实现
    nV     : LREAL; // 合并后的无符号值
END_VAR
VAR CONSTANT
    DL_16  : LREAL := 65536.0;
    DL_M   : LREAL := 65535.0;
END_VAR
VAR
    nHi : LREAL;
    nLo : LREAL;
END_VAR

// 段 1｜预置
bNa := FALSE;
nV := 0.0;

// 段 2｜字转无符号（负值按 0xFFFF 掩码解释）
nHi := DINT_TO_LREAL(nHighW);
nLo := DINT_TO_LREAL(nLowW);
IF nHi < 0.0 THEN
    nHi := nHi + DL_16;
END_IF;
IF nLo < 0.0 THEN
    nLo := nLo + DL_16;
END_IF;

// 段 3｜合并与未实现判定
nV := nHi * DL_16 + nLo;
IF (nHi = DL_M) AND (nLo = DL_M) THEN
    bNa := TRUE;
END_IF;

FC_DL_SunSpecModbusAcc32Merge := nV * EXPT(10.0, rSf);
END_FUNCTION
