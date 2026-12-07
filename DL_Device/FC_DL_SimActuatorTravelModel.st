(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimActuatorTravelModel
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   执行器行程一阶仿真：命令经上下限钳位、死区抑制后按最大速率逼近，输出饱和与死区标志。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；速率限幅按 %/s × dt，保证同一 dt 下步长与真实伺服一致
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCmdPct        : REAL                     ｜ 位置命令（%）
// [IN  ] rPosFbPct      : REAL                     ｜ 当前反馈位置（%）
// [IN  ] rRatePctS      : REAL                     ｜ 最大行程速率（%/s）
// [IN  ] rDtS           : REAL                     ｜ 仿真步长（s）
// [IN  ] rDeadbandPct   : REAL                     ｜ 死区（%）
// [IN  ] rMinPct        : REAL                     ｜ 机械下限（%）
// [IN  ] rMaxPct        : REAL                     ｜ 机械上限（%）
// [OUT ] rPosOutPct     : REAL                     ｜ 下一拍位置（%）
// [OUT ] bSaturated     : BOOL                     ｜ 命令越机械限
// [OUT ] bInDeadband    : BOOL                     ｜ 位于死区内
// [OUT ] rStepPct       : REAL                     ｜ 本拍行程量（%）
// [LOC ] rSp            : REAL                     ｜ 钳位后设定
// [LOC ] rErr           : REAL                     ｜ 位置偏差
// [LOC ] rStep          : REAL                     ｜ 最大步长
// 计算口径 / formula:
//   sp=clamp(cmd,min,max)；err=sp-fb；|err|≤db 不动；否则步进 min(|err|, rate*dt)
// 调用示例 / usage:
//   r := FC_DL_SimActuatorTravelModel(rCmdPct := 60.0, rPosFbPct := 10.0, rRatePctS := 20.0,
//                rDtS := 0.5, rDeadbandPct := 0.5, rMinPct := 0.0,
//                rMaxPct := 100.0, rPosOutPct => 20.0, bSaturated => FALSE,
//                bInDeadband => FALSE, rStepPct => 10.0);
//   // 偏差 50%，0.5 s 最多走 10%，本拍到 20% → rPosOutPct=20.0；bSaturated=FALSE；bInDeadband=FALSE；rStepPct=10.0
// 扫描周期 / scan:  每仿真步一次；dt 应等于实际任务周期，速率限幅才等价于真实伺服
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimActuatorTravelModel : BOOL
VAR_INPUT
    rCmdPct        : REAL                      ;  // 位置命令（%） / 
    rPosFbPct      : REAL                      ;  // 当前反馈位置（%） / 
    rRatePctS      : REAL                      ;  // 最大行程速率（%/s） / 
    rDtS           : REAL                      ;  // 仿真步长（s） / 
    rDeadbandPct   : REAL                      ;  // 死区（%） / 
    rMinPct        : REAL                      ;  // 机械下限（%） / 
    rMaxPct        : REAL                      ;  // 机械上限（%） / 
END_VAR
VAR_OUTPUT
    rPosOutPct     : REAL                      ;  // 下一拍位置（%） / 
    bSaturated     : BOOL                      ;  // 命令越机械限 / 
    bInDeadband    : BOOL                      ;  // 位于死区内 / 
    rStepPct       : REAL                      ;  // 本拍行程量（%） / 
END_VAR
VAR
    rSp            : REAL                      ;  // 钳位后设定 / 
    rErr           : REAL                      ;  // 位置偏差 / 
    rStep          : REAL                      ;  // 最大步长 / 
END_VAR
VAR CONSTANT
    RATE_MIN                  : REAL     := 0.001            ;  // 速率下限防除零 / min rate
END_VAR
rSp := rCmdPct;
bSaturated := (rCmdPct > rMaxPct) OR (rCmdPct < rMinPct);
IF rSp > rMaxPct THEN
    rSp := rMaxPct;
END_IF;
IF rSp < rMinPct THEN
    rSp := rMinPct;
END_IF;
rErr := rSp - rPosFbPct;
IF ABS(rErr) <= rDeadbandPct THEN
    bInDeadband := TRUE;
    rPosOutPct := rPosFbPct;
    rStepPct := 0.0;
ELSE
    bInDeadband := FALSE;
    rStep := rRatePctS * rDtS;
    IF rStep < RATE_MIN THEN
        rStep := RATE_MIN;
    END_IF;
    IF rErr > rStep THEN
        rPosOutPct := rPosFbPct + rStep;
    ELSIF rErr < -rStep THEN
        rPosOutPct := rPosFbPct - rStep;
    ELSE
        rPosOutPct := rSp;
    END_IF;
    rStepPct := rPosOutPct - rPosFbPct;
END_IF;
END_FUNCTION
