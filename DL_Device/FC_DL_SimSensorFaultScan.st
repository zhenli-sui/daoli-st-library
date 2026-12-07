(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimSensorFaultScan
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   仿真 4-20 mA 传感器三类故障：断线（电流低于 NE43 下故障带）、超量程（高于上故障带）、
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；断线时 PV 保持上拍值（零阶保持），故障码 0/1/2/3 互斥
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rRawMa         : REAL                     ｜ 回路电流（mA）
// [IN  ] rRangeLo       : REAL                     ｜ 量程下限（工程量）
// [IN  ] rRangeHi       : REAL                     ｜ 量程上限（工程量）
// [IN  ] rLastPv        : REAL                     ｜ 上拍 PV（零阶保持用）
// [IN  ] rJumpLim       : REAL                     ｜ 允许单拍跳变（工程量）
// [OUT ] rPv            : REAL                     ｜ 工程量 PV
// [OUT ] bWireBreak     : BOOL                     ｜ 断线标志
// [OUT ] bOverRange     : BOOL                     ｜ 超量程标志
// [OUT ] bJump          : BOOL                     ｜ 单拍跳变超限
// [OUT ] nFaultCode     : INT                      ｜ 故障码 0 正常 1 断线 2 超量程 3 跳变
// [LOC ] rSpan          : REAL                     ｜ 量程跨度
// [LOC ] rCalc          : REAL                     ｜ 折算值
// 计算口径 / formula:
//   PV=lo+(mA-4)/16*(hi-lo)；mA<3.6→断线保持；mA>21→超量程；|PV-last|>jump→码 3
// 调用示例 / usage:
//   r := FC_DL_SimSensorFaultScan(rRawMa := 12.0, rRangeLo := 0.0, rRangeHi := 100.0,
//                rLastPv := 48.0, rJumpLim := 10.0, rPv => 50.0,
//                bWireBreak => FALSE, bOverRange => FALSE, bJump => FALSE,
//                nFaultCode => 0);
//   // 12 mA 对应 50%，PV=50，无故障 → rPv=50.0；bWireBreak=FALSE；bOverRange=FALSE；bJump=FALSE；nFaultCode=0
// 扫描周期 / scan:  每采样周期一次（典型 100 ms）；断线判定需连续 2~3 拍去抖，本函数只做单拍判定
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimSensorFaultScan : BOOL
VAR_INPUT
    rRawMa         : REAL                      ;  // 回路电流（mA） / 
    rRangeLo       : REAL                      ;  // 量程下限（工程量） / 
    rRangeHi       : REAL                      ;  // 量程上限（工程量） / 
    rLastPv        : REAL                      ;  // 上拍 PV（零阶保持用） / 
    rJumpLim       : REAL                      ;  // 允许单拍跳变（工程量） / 
END_VAR
VAR_OUTPUT
    rPv            : REAL                      ;  // 工程量 PV / 
    bWireBreak     : BOOL                      ;  // 断线标志 / 
    bOverRange     : BOOL                      ;  // 超量程标志 / 
    bJump          : BOOL                      ;  // 单拍跳变超限 / 
    nFaultCode     : INT                       ;  // 故障码 0 正常 1 断线 2 超量程 3 跳变 / 
END_VAR
VAR
    rSpan          : REAL                      ;  // 量程跨度 / 
    rCalc          : REAL                      ;  // 折算值 / 
END_VAR
VAR CONSTANT
    MA_LO                     : REAL     := 3.6              ;  // NE43 下故障带 / NE43 low
    MA_HI                     : REAL     := 21.0             ;  // NE43 上故障带 / NE43 high
    MA_ZERO                   : REAL     := 4.0              ;  // 零点电流 / zero mA
    MA_SPAN                   : REAL     := 16.0             ;  // 满量程电流差 / span mA
END_VAR
rSpan := rRangeHi - rRangeLo;
IF rRawMa < MA_LO THEN
    bWireBreak := TRUE;
ELSE
    bWireBreak := FALSE;
END_IF;
IF rRawMa > MA_HI THEN
    bOverRange := TRUE;
ELSE
    bOverRange := FALSE;
END_IF;
rCalc := rRangeLo + (rRawMa - MA_ZERO) * rSpan / MA_SPAN;
IF bWireBreak THEN
    rPv := rLastPv;
ELSIF bOverRange THEN
    rPv := rRangeHi;
ELSE
    rPv := rCalc;
END_IF;
IF ABS(rPv - rLastPv) > rJumpLim THEN
    bJump := TRUE;
ELSE
    bJump := FALSE;
END_IF;
IF bWireBreak THEN
    nFaultCode := 1;
ELSIF bOverRange THEN
    nFaultCode := 2;
ELSIF bJump THEN
    nFaultCode := 3;
ELSE
    nFaultCode := 0;
END_IF;
END_FUNCTION
