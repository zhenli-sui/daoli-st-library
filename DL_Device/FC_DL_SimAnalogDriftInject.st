(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimAnalogDriftInject
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   模拟量通道误差注入：增益误差（%）、零点漂移（工程量）与确定性噪声叠加，按满量程给出误差占比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；误差以满量程百分比表达，便于与变送器精度等级（±0.1%/±0.5% FS）直接比对
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTrueVal       : REAL                     ｜ 真值（工程量）
// [IN  ] rGainErrPct    : REAL                     ｜ 增益误差（%）
// [IN  ] rZeroDrift     : REAL                     ｜ 零点漂移（工程量）
// [IN  ] rNoiseAmp      : REAL                     ｜ 噪声幅值（工程量）
// [IN  ] rClockS        : REAL                     ｜ 仿真时钟（s）
// [IN  ] rNoiseHz       : REAL                     ｜ 噪声频率（Hz）
// [IN  ] rSpanFs        : REAL                     ｜ 满量程跨度（工程量）
// [OUT ] rMeas          : REAL                     ｜ 测量值
// [OUT ] rErrPctFs      : REAL                     ｜ 误差（%FS）
// [OUT ] bOutOfTol      : BOOL                     ｜ 超差
// [OUT ] rNoiseNow      : REAL                     ｜ 本拍噪声分量
// [LOC ] rMeas0         : REAL                     ｜ 无噪测量
// [LOC ] rNz            : REAL                     ｜ 噪声分量
// 计算口径 / formula:
//   meas=true*(1+g/100)+zero+noise*sin(2πft)；err=(meas-true)/FS*100；|err|>0.5→超差
// 调用示例 / usage:
//   r := FC_DL_SimAnalogDriftInject(rTrueVal := 50.0, rGainErrPct := 0.4, rZeroDrift := 0.1,
//                rNoiseAmp := 0.0, rClockS := 0.0, rNoiseHz := 1.0,
//                rSpanFs := 100.0, rMeas => 50.3, rErrPctFs => 0.3,
//                bOutOfTol => FALSE, rNoiseNow => 0.0);
//   // 增益 0.4% → 0.2 单位、零点 0.1 → 50.3，误差 0.3 %FS 未超差 → rMeas=50.3；rErrPctFs=0.3；bOutOfTol=FALSE；rNoiseNow=0.0
// 扫描周期 / scan:  每采样周期一次；噪声频率应低于 0.5/采样周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimAnalogDriftInject : BOOL
VAR_INPUT
    rTrueVal       : REAL                      ;  // 真值（工程量） / 
    rGainErrPct    : REAL                      ;  // 增益误差（%） / 
    rZeroDrift     : REAL                      ;  // 零点漂移（工程量） / 
    rNoiseAmp      : REAL                      ;  // 噪声幅值（工程量） / 
    rClockS        : REAL                      ;  // 仿真时钟（s） / 
    rNoiseHz       : REAL                      ;  // 噪声频率（Hz） / 
    rSpanFs        : REAL                      ;  // 满量程跨度（工程量） / 
END_VAR
VAR_OUTPUT
    rMeas          : REAL                      ;  // 测量值 / 
    rErrPctFs      : REAL                      ;  // 误差（%FS） / 
    bOutOfTol      : BOOL                      ;  // 超差 / 
    rNoiseNow      : REAL                      ;  // 本拍噪声分量 / 
END_VAR
VAR
    rMeas0         : REAL                      ;  // 无噪测量 / 
    rNz            : REAL                      ;  // 噪声分量 / 
END_VAR
VAR CONSTANT
    TOL_PCT                   : REAL     := 0.5              ;  // 允许误差 %FS / tolerance
    TWO_PI                    : REAL     := 6.2831853        ;  // 2π / two pi
END_VAR
rNz := rNoiseAmp * SIN(TWO_PI * rNoiseHz * rClockS);
rNoiseNow := rNz;
rMeas0 := rTrueVal * (1.0 + rGainErrPct / 100.0) + rZeroDrift;
rMeas := rMeas0 + rNz;
IF rSpanFs > 0.0 THEN
    rErrPctFs := 100.0 * (rMeas - rTrueVal) / rSpanFs;
ELSE
    rErrPctFs := 0.0;
END_IF;
bOutOfTol := ABS(rErrPctFs) > TOL_PCT;
END_FUNCTION
