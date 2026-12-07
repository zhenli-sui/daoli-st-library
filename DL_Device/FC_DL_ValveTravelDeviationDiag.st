(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveTravelDeviationDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   行程偏差诊断：命令与阀位反馈之差按限值分级，并按「连续超限拍数」给出确认标志（延时确认）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；确认只依赖输入计数，去抖时长由调用方按扫描周期折算成拍数
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCmdPct        : REAL                     ｜ 阀位命令（%）
// [IN  ] rFbPct         : REAL                     ｜ 阀位反馈（%）
// [IN  ] rDevLimPct     : REAL                     ｜ 偏差限值（%）
// [IN  ] nDevCycles     : DINT                     ｜ 已连续超限拍数
// [IN  ] nConfirmCycles : DINT                     ｜ 确认所需拍数
// [OUT ] rDevPct        : REAL                     ｜ 当前偏差（%，带符号）
// [OUT ] bOverLimit     : BOOL                     ｜ 本拍超限
// [OUT ] bConfirmed     : BOOL                     ｜ 已确认（超限持续）
// [OUT ] rMaxAbsPct     : REAL                     ｜ 绝对偏差
// [LOC ] rDev           : REAL                     ｜ 偏差
// [LOC ] rAbs           : REAL                     ｜ 绝对值
// 计算口径 / formula:
//   dev=cmd-fb；over=|dev|>lim；confirmed=nDevCycles≥confirm
// 调用示例 / usage:
//   r := FC_DL_ValveTravelDeviationDiag(rCmdPct := 60.0, rFbPct := 54.5, rDevLimPct := 3.0,
//                nDevCycles := 12, nConfirmCycles := 10, rDevPct => 5.5,
//                bOverLimit => TRUE, bConfirmed => TRUE, rMaxAbsPct => 5.5);
//   // 偏差 5.5%，连续 12 拍超限 → 确认卡涩 → rDevPct=5.5；bOverLimit=TRUE；bConfirmed=TRUE；rMaxAbsPct=5.5
// 扫描周期 / scan:  每个控制周期一次；确认拍数 = 去抖时间 / 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveTravelDeviationDiag : BOOL
VAR_INPUT
    rCmdPct        : REAL                      ;  // 阀位命令（%） / 
    rFbPct         : REAL                      ;  // 阀位反馈（%） / 
    rDevLimPct     : REAL                      ;  // 偏差限值（%） / 
    nDevCycles     : DINT                      ;  // 已连续超限拍数 / 
    nConfirmCycles : DINT                      ;  // 确认所需拍数 / 
END_VAR
VAR_OUTPUT
    rDevPct        : REAL                      ;  // 当前偏差（%，带符号） / 
    bOverLimit     : BOOL                      ;  // 本拍超限 / 
    bConfirmed     : BOOL                      ;  // 已确认（超限持续） / 
    rMaxAbsPct     : REAL                      ;  // 绝对偏差 / 
END_VAR
VAR
    rDev           : REAL                      ;  // 偏差 / 
    rAbs           : REAL                      ;  // 绝对值 / 
END_VAR
VAR CONSTANT
    R153_VER : REAL := 1.0;  // 版本占位，防空段 / placeholder
END_VAR
rDev := rCmdPct - rFbPct;
rDevPct := rDev;
rAbs := ABS(rDev);
rMaxAbsPct := rAbs;
bOverLimit := rAbs > rDevLimPct;
bConfirmed := bOverLimit AND (nDevCycles >= nConfirmCycles);
END_FUNCTION
