(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusScaleFactorApply
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   SunSpec 比例因子应用：SF 为有符号 16 位，允许 -10~10；点值 × 10^SF 得工程量。
 *   SF 越界或为"未实现"(0x8000) 时必须回退到 1，不能直接把 0x8000 当指数算——
 *   那会得到 0.0 或无穷，现场表现为"功率计读数全是 0"。
 * 溯源 (Origin)         : 道莅自研 · 依据 SunSpec Modbus 规范 第 6 节 Scale Factor 与 Not-Implemented 约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 点值 有符号/无符号整数，SF 有符号 16 位
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rRawValue   点原始值（已按点类型转 REAL）
//   nScaleFactor 比例因子（有符号；-10~10 合法）
//   bSfNa       SF 是否为未实现标记
// 计算口径 / formula:
//   sf_eff = (bSfNa 或 |sf|>10) ? 0 : sf
//   工程量 = raw × 10^sf_eff
//   注：sf_eff=0 即原值，等价于"设备未给标定"，与规范一致
// 调用示例 / usage:
//   rVal := FC_DL_SunSpecModbusScaleFactorApply(rRawValue := 4152.0, nScaleFactor := -2,
//           bSfNa := FALSE, bSfFallback => bFb);
// 扫描周期 / 按需（每个点解析时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusScaleFactorApply : REAL
VAR_INPUT
    rRawValue    : REAL;  // 原始值
    nScaleFactor : INT;   // 比例因子
    bSfNa        : BOOL;  // SF 未实现
END_VAR
VAR_OUTPUT
    bSfFallback  : BOOL;  // TRUE = 使用了回退 SF=0
    nSfUsed      : INT;   // 实际使用的 SF
END_VAR
VAR CONSTANT
    DL_10   : INT := 10;
    DL_0    : INT := 0;
    DL_10R  : REAL := 10.0;
END_VAR
VAR
    nSf  : INT;
    rAbs : INT;
END_VAR

// 段 1｜预置
bSfFallback := FALSE;
nSf := DL_0;

// 段 2｜SF 合法性（越界一律回退 0，不夹到边界，避免静默放大 10 倍）
IF bSfNa THEN
    bSfFallback := TRUE;
ELSE
    rAbs := nScaleFactor;
    IF rAbs < 0 THEN
        rAbs := -rAbs;
    END_IF;
    IF rAbs > DL_10 THEN
        bSfFallback := TRUE;
    ELSE
        nSf := nScaleFactor;
    END_IF;
END_IF;
nSfUsed := nSf;

// 段 3｜应用比例因子
FC_DL_SunSpecModbusScaleFactorApply := rRawValue * EXPT(DL_10R, DINT_TO_REAL(nSf));
END_FUNCTION
