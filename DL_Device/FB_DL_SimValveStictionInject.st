(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimValveStictionInject
 * 类型 (Type)           : FB（功能块，状态内藏）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   阀门粘滞故障注入：命令变化未超过粘滞带时阀位不动，超过后按滑移速率跳变，用于整定算法回放。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 状态外置可选；不注入时退化为速率限幅跟随器，便于同一实例切换正常/故障工况
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bEnable        : BOOL                     ｜ 使能
// [IN  ] bInject        : BOOL                     ｜ 注入粘滞
// [IN  ] rCmdPct        : REAL                     ｜ 阀位命令（%）
// [IN  ] rDtS           : REAL                     ｜ 步长（s）
// [IN  ] rStickPct      : REAL                     ｜ 粘滞带（%）
// [IN  ] rSlipPctS      : REAL                     ｜ 滑移速率（%/s）
// [OUT ] rPosPct        : REAL                     ｜ 阀位反馈（%）
// [OUT ] bStuck         : BOOL                     ｜ 当前粘住
// [OUT ] bSlip          : BOOL                     ｜ 本拍发生滑移
// [OUT ] nStickCount    : DINT                     ｜ 累计粘住次数
// [LOC ] rPos           : REAL                     ｜ 内部阀位
// [LOC ] bInit          : BOOL                     ｜ 首次调用初始化
// [LOC ] bWasStuck      : BOOL                     ｜ 上拍粘住态
// [LOC ] rErr           : REAL                     ｜ 命令偏差
// [LOC ] rStep          : REAL                     ｜ 最大滑移量
// 计算口径 / formula:
//   |cmd-pos|≤stick 且注入 → 粘住；否则按 slip*dt 逼近命令；粘住上升沿计数
// 调用示例 / usage:
//   r := FB_DL_SimValveStictionInject(bEnable := TRUE, bInject := TRUE, rCmdPct := 52.0,
//                rDtS := 0.1, rStickPct := 3.0, rSlipPctS := 10.0,
//                rPosPct => 50.0, bStuck => TRUE, bSlip => FALSE,
//                nStickCount => 1);
//   // 命令 52% 距 50% 仅 2% 在粘滞带内 → 粘住，阀位保持 50% → rPosPct=50.0；bStuck=TRUE；bSlip=FALSE；nStickCount=1
// 扫描周期 / scan:  每个控制周期一次；粘滞带应与定位器死区区分（死区 <0.5%，粘滞 1~5%）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimValveStictionInject
VAR_INPUT
    bEnable        : BOOL                      ;  // 使能 / 
    bInject        : BOOL                      ;  // 注入粘滞 / 
    rCmdPct        : REAL                      ;  // 阀位命令（%） / 
    rDtS           : REAL                      ;  // 步长（s） / 
    rStickPct      : REAL                      ;  // 粘滞带（%） / 
    rSlipPctS      : REAL                      ;  // 滑移速率（%/s） / 
END_VAR
VAR_OUTPUT
    rPosPct        : REAL                      ;  // 阀位反馈（%） / 
    bStuck         : BOOL                      ;  // 当前粘住 / 
    bSlip          : BOOL                      ;  // 本拍发生滑移 / 
    nStickCount    : DINT                      ;  // 累计粘住次数 / 
END_VAR
VAR
    rPos           : REAL                      ;  // 内部阀位 / 
    bInit          : BOOL                      ;  // 首次调用初始化 / 
    bWasStuck      : BOOL                      ;  // 上拍粘住态 / 
    rErr           : REAL                      ;  // 命令偏差 / 
    rStep          : REAL                      ;  // 最大滑移量 / 
END_VAR
VAR CONSTANT
    SLIP_MIN                  : REAL     := 0.001            ;  // 滑移速率下限 / min slip
END_VAR
IF NOT bInit THEN
    rPos := 50.0;          // 初始阀位取中位，仿真从 50% 起
    bInit := TRUE;
END_IF;
IF NOT bEnable THEN
    rPos := rCmdPct;
    bStuck := FALSE;
    bSlip := FALSE;
    bWasStuck := FALSE;
    rPosPct := rPos;
    RETURN;
END_IF;
rErr := rCmdPct - rPos;
rStep := rSlipPctS * rDtS;
IF rStep < SLIP_MIN THEN
    rStep := SLIP_MIN;
END_IF;
IF bInject AND (ABS(rErr) <= rStickPct) THEN
    bStuck := TRUE;
    bSlip := FALSE;
ELSE
    bStuck := FALSE;
    IF ABS(rErr) <= rStep THEN
        rPos := rCmdPct;
        bSlip := TRUE;
    ELSE
        IF rErr > 0.0 THEN
            rPos := rPos + rStep;
        ELSE
            rPos := rPos - rStep;
        END_IF;
        bSlip := TRUE;
    END_IF;
END_IF;
IF bStuck AND NOT bWasStuck THEN
    nStickCount := nStickCount + 1;
END_IF;
bWasStuck := bStuck;
rPosPct := rPos;
END_FUNCTION_BLOCK
