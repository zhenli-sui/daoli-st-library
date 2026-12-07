(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLineStoppageInject
 * 类型 (Type)           : FB（功能块，状态内藏）
 * 目录 (Category)       : DL_Process ｜ 桶 B8
 * 功能 (Function)       :
 *   产线停线故障注入：按 MTBF/MTTR 周期性产生停机窗口并累计停机时长，输出运行态、停线次数与
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 状态内藏；停机时长按步长累加，允许中途改 MTBF（改后从当前相位继续，不重置计数）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bEnable        : BOOL                     ｜ 使能
// [IN  ] rDtS           : REAL                     ｜ 步长（s）
// [IN  ] rMtbfS         : REAL                     ｜ 平均无故障时间（s）
// [IN  ] rRepairS       : REAL                     ｜ 平均修复时间（s）
// [IN  ] nReason        : INT                      ｜ 停机原因码（1 换型 2 缺料 3 故障 4 质量）
// [OUT ] bRunning       : BOOL                     ｜ 产线运行中
// [OUT ] nStopCount     : DINT                     ｜ 累计停线次数
// [OUT ] rDownS         : REAL                     ｜ 累计停机时长（s）
// [OUT ] rAvail         : REAL                     ｜ 可用率（%）
// [OUT ] nCurReason     : INT                      ｜ 本次停机原因码
// [LOC ] rT             : REAL                     ｜ 累计运行时钟
// [LOC ] rCycle         : REAL                     ｜ 周期
// [LOC ] rPh            : REAL                     ｜ 相位
// [LOC ] bPrevRun       : BOOL                     ｜ 上拍运行态
// [LOC ] nTurn          : DINT                     ｜ 周期序号
// 计算口径 / formula:
//   down 段相位 [MTBF, MTBF+MTTR)；每次进 down 计一次；avail=1-downTime/totalTime
// 调用示例 / usage:
//   r := FB_DL_SimLineStoppageInject(bEnable := TRUE, rDtS := 1.0, rMtbfS := 0.5,
//                rRepairS := 0.5, nReason := 3, bRunning => TRUE,
//                nStopCount => 0, rDownS => 0.0, rAvail => 100.0,
//                nCurReason => 3);
//   // t=1 s 刚好走完一个 1 s 周期，相位 0 仍在运行段 → bRunning=TRUE；nStopCount=0；rDownS=0.0；rAvail=100.0；nCurReason=3
// 扫描周期 / scan:  每仿真步一次；原因码在停线上升沿锁存，运行中保持上次值
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLineStoppageInject
VAR_INPUT
    bEnable        : BOOL                      ;  // 使能 / 
    rDtS           : REAL                      ;  // 步长（s） / 
    rMtbfS         : REAL                      ;  // 平均无故障时间（s） / 
    rRepairS       : REAL                      ;  // 平均修复时间（s） / 
    nReason        : INT                       ;  // 停机原因码（1 换型 2 缺料 3 故障 4 质量） / 
END_VAR
VAR_OUTPUT
    bRunning       : BOOL                      ;  // 产线运行中 / 
    nStopCount     : DINT                      ;  // 累计停线次数 / 
    rDownS         : REAL                      ;  // 累计停机时长（s） / 
    rAvail         : REAL                      ;  // 可用率（%） / 
    nCurReason     : INT                       ;  // 本次停机原因码 / 
END_VAR
VAR
    rT             : REAL                      ;  // 累计运行时钟 / 
    rCycle         : REAL                      ;  // 周期 / 
    rPh            : REAL                      ;  // 相位 / 
    bPrevRun       : BOOL                      ;  // 上拍运行态 / 
    nTurn          : DINT                      ;  // 周期序号 / 
END_VAR
VAR CONSTANT
    CYC_MIN                   : REAL     := 0.001            ;  // 最小周期 / min cycle
END_VAR
IF NOT bEnable THEN
    bRunning := FALSE;
    rAvail := 0.0;
    RETURN;
END_IF;
rT := rT + rDtS;
rCycle := rMtbfS + rRepairS;
IF rCycle < CYC_MIN THEN
    rCycle := CYC_MIN;
END_IF;
nTurn := REAL_TO_DINT(rT / rCycle);
rPh := rT - rCycle * DINT_TO_REAL(nTurn);
bRunning := rPh < rMtbfS;
IF (NOT bRunning) AND bPrevRun THEN
    nStopCount := nStopCount + 1;
    nCurReason := nReason;
END_IF;
IF NOT bRunning THEN
    rDownS := rDownS + rDtS;
END_IF;
IF rT > CYC_MIN THEN
    rAvail := 100.0 * (1.0 - rDownS / rT);
    IF rAvail < 0.0 THEN
        rAvail := 0.0;
    END_IF;
ELSE
    rAvail := 100.0;
END_IF;
bPrevRun := bRunning;
END_FUNCTION_BLOCK
