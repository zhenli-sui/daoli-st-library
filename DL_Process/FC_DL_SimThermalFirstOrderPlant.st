(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimThermalFirstOrderPlant
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B8
 * 功能 (Function)       :
 *   一阶集总热容对象前向欧拉仿真：给定加热功率、热容、散热系数与环境温度，输出下一拍温度、
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；显式欧拉，稳定性要求 dt < C/UA（函数内检出并钳位到 0.5·C/UA）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rQw            : REAL                     ｜ 净加热功率（W）
// [IN  ] rCjk           : REAL                     ｜ 热容（J/K）
// [IN  ] rUawk          : REAL                     ｜ 散热系数 UA（W/K）
// [IN  ] rTambC         : REAL                     ｜ 环境温度（°C）
// [IN  ] rTprevC        : REAL                     ｜ 上拍温度（°C）
// [IN  ] rDtS           : REAL                     ｜ 仿真步长（s）
// [OUT ] rTnextC        : REAL                     ｜ 下一拍温度（°C）
// [OUT ] rTauS          : REAL                     ｜ 时间常数 C/UA（s）
// [OUT ] rSteadyC       : REAL                     ｜ 稳态温度（°C）
// [OUT ] bStable        : BOOL                     ｜ 步长满足稳定性
// [LOC ] rDt            : REAL                     ｜ 实际使用步长
// [LOC ] rDtMax         : REAL                     ｜ 稳定步长上限
// [LOC ] rDtdT          : REAL                     ｜ 温度增量
// 计算口径 / formula:
//   T+=dt*(Q-UA*(T-Tamb))/C；tau=C/UA；Tss=Tamb+Q/UA；稳定条件 dt<C/UA
// 调用示例 / usage:
//   r := FC_DL_SimThermalFirstOrderPlant(rQw := 500.0, rCjk := 20000.0, rUawk := 50.0,
//                rTambC := 20.0, rTprevC := 20.0, rDtS := 1.0,
//                rTnextC => 20.025, rTauS => 400.0, rSteadyC => 30.0,
//                bStable => TRUE);
//   // tau=400 s，稳态 30 °C，1 s 后 20.025 °C → rTnextC=20.025；rTauS=400.0；rSteadyC=30.0；bStable=TRUE
// 扫描周期 / scan:  每仿真步一次；步长建议 ≤ tau/10，否则一阶欧拉会失真
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimThermalFirstOrderPlant : BOOL
VAR_INPUT
    rQw            : REAL                      ;  // 净加热功率（W） / 
    rCjk           : REAL                      ;  // 热容（J/K） / 
    rUawk          : REAL                      ;  // 散热系数 UA（W/K） / 
    rTambC         : REAL                      ;  // 环境温度（°C） / 
    rTprevC        : REAL                      ;  // 上拍温度（°C） / 
    rDtS           : REAL                      ;  // 仿真步长（s） / 
END_VAR
VAR_OUTPUT
    rTnextC        : REAL                      ;  // 下一拍温度（°C） / 
    rTauS          : REAL                      ;  // 时间常数 C/UA（s） / 
    rSteadyC       : REAL                      ;  // 稳态温度（°C） / 
    bStable        : BOOL                      ;  // 步长满足稳定性 / 
END_VAR
VAR
    rDt            : REAL                      ;  // 实际使用步长 / 
    rDtMax         : REAL                      ;  // 稳定步长上限 / 
    rDtdT          : REAL                      ;  // 温度增量 / 
END_VAR
VAR CONSTANT
    C_MIN                     : REAL     := 1.0              ;  // 热容下限 / min C
    UA_MIN                    : REAL     := 0.001            ;  // UA 下限防除零 / min UA
END_VAR
rDtMax := 0.5 * rCjk / UA_MIN;
IF rUawk > UA_MIN THEN
    rDtMax := 0.5 * rCjk / rUawk;
END_IF;
rDt := rDtS;
IF rDt > rDtMax THEN
    rDt := rDtMax;
    bStable := FALSE;
ELSE
    bStable := TRUE;
END_IF;
IF rCjk < C_MIN THEN
    rTauS := 0.0;
    rTnextC := rTprevC;
    rSteadyC := rTambC;
ELSE
    rTauS := rCjk / rUawk;
    rSteadyC := rTambC + rQw / rUawk;
    rDtdT := rDt * (rQw - rUawk * (rTprevC - rTambC)) / rCjk;
    rTnextC := rTprevC + rDtdT;
END_IF;
END_FUNCTION
