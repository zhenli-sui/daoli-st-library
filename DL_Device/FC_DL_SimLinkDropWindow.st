(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLinkDropWindow
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   按 MTBF/MTTR 周期把仿真时钟折算成「链路通/断」窗口，输出当前状态、周期相位、
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；输入时钟单调递增（REAL 秒）；输出与调用次数无关，可任意重算
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rClockS        : REAL                     ｜ 仿真时钟（秒，单调递增）
// [IN  ] rMtbfS         : REAL                     ｜ 平均无故障时间 MTBF（秒）
// [IN  ] rMttrS         : REAL                     ｜ 平均修复时间 MTTR（秒）
// [IN  ] rPhaseOffS     : REAL                     ｜ 相位偏移（秒，用于错开多台设备）
// [OUT ] bLinkUp        : BOOL                     ｜ 链路当前通断
// [OUT ] rPhaseS        : REAL                     ｜ 周期内相位（0..MTBF+MTTR）
// [OUT ] rAvail         : REAL                     ｜ 稳态可用度 MTBF/(MTBF+MTTR)
// [OUT ] rNextDropS     : REAL                     ｜ 距下一次状态翻转（秒）
// [LOC ] rCycle         : REAL                     ｜ 周期 MTBF+MTTR
// [LOC ] rPh            : REAL                     ｜ 相位工作值
// [LOC ] nTurn          : DINT                     ｜ 周期序号
// 计算口径 / formula:
//   cycle=MTBF+MTTR；phase=((clock+offset) mod cycle)；up ⇔ phase<MTBF；avail=MTBF/cycle
// 调用示例 / usage:
//   r := FC_DL_SimLinkDropWindow(rClockS := 1000.0, rMtbfS := 3600.0, rMttrS := 60.0,
//                rPhaseOffS := 0.0, bLinkUp => TRUE, rPhaseS => 1000.0,
//                rAvail => 0.9836, rNextDropS => 2600.0);
//   // 10 分 40 秒相位 1000 s，链路在线，距掉线 2600 s → bLinkUp=TRUE；rPhaseS=1000.0；rAvail=0.9836；rNextDropS=2600.0
// 扫描周期 / scan:  纯函数，每扫描周期可调用一次；建议与仿真步长同频（10~100 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLinkDropWindow : BOOL
VAR_INPUT
    rClockS        : REAL                      ;  // 仿真时钟（秒，单调递增） / 
    rMtbfS         : REAL                      ;  // 平均无故障时间 MTBF（秒） / 
    rMttrS         : REAL                      ;  // 平均修复时间 MTTR（秒） / 
    rPhaseOffS     : REAL                      ;  // 相位偏移（秒，用于错开多台设备） / 
END_VAR
VAR_OUTPUT
    bLinkUp        : BOOL                      ;  // 链路当前通断 / 
    rPhaseS        : REAL                      ;  // 周期内相位（0..MTBF+MTTR） / 
    rAvail         : REAL                      ;  // 稳态可用度 MTBF/(MTBF+MTTR) / 
    rNextDropS     : REAL                      ;  // 距下一次状态翻转（秒） / 
END_VAR
VAR
    rCycle         : REAL                      ;  // 周期 MTBF+MTTR / 
    rPh            : REAL                      ;  // 相位工作值 / 
    nTurn          : DINT                      ;  // 周期序号 / 
END_VAR
VAR CONSTANT
    MIN_CYCLE_S               : REAL     := 0.001            ;  // 最小周期 / min cycle
END_VAR
rCycle := rMtbfS + rMttrS;
IF rCycle < MIN_CYCLE_S THEN
    rCycle := MIN_CYCLE_S;
END_IF;
rPh := rClockS + rPhaseOffS;
nTurn := REAL_TO_DINT(rPh / rCycle);
rPh := rPh - rCycle * DINT_TO_REAL(nTurn);
IF rPh < 0.0 THEN
    rPh := rPh + rCycle;
END_IF;
rPhaseS := rPh;
bLinkUp := rPh < rMtbfS;
rAvail := rMtbfS / rCycle;
IF bLinkUp THEN
    rNextDropS := rMtbfS - rPh;
ELSE
    rNextDropS := rCycle - rPh;
END_IF;
END_FUNCTION
