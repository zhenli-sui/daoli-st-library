(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PositionerZeroDriftDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   定位器零点漂移：全关位多次反馈均值与标定零点之差即漂移量，并给出命令补偿值供在线修正。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；仅用全关（或全开）实测均值，避免行程中段受回差影响；补偿量为建议值不自动下装
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rZeroMeanPct   : REAL                     ｜ 全关位反馈均值（%）
// [IN  ] rZeroCalPct    : REAL                     ｜ 标定零点（%）
// [IN  ] rTolPct        : REAL                     ｜ 允许漂移（%）
// [OUT ] rDriftPct      : REAL                     ｜ 漂移量（%，带符号）
// [OUT ] bOutOfTol      : BOOL                     ｜ 超允许漂移
// [OUT ] rCompCmdPct    : REAL                     ｜ 建议补偿命令（%）
// [OUT ] rRatio         : REAL                     ｜ 漂移/容差倍数
// [LOC ] rDr            : REAL                     ｜ 漂移
// 计算口径 / formula:
//   drift=mean-cal；comp=cmd-drift；|drift|>tol 判超差
// 调用示例 / usage:
//   r := FC_DL_PositionerZeroDriftDiag(rZeroMeanPct := 1.8, rZeroCalPct := 0.2, rTolPct := 0.5,
//                rDriftPct => 1.6, bOutOfTol => TRUE, rCompCmdPct => -1.4,
//                rRatio => 3.2);
//   // 全关位读到 1.8% → 漂移 1.6%，超 0.5 容差 3.2 倍 → rDriftPct=1.6；bOutOfTol=TRUE；rCompCmdPct=-1.4；rRatio=3.2
// 扫描周期 / scan:  每次全关保位 ≥10 s 时取均值；每班累计 3 次取中位数更稳
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PositionerZeroDriftDiag : BOOL
VAR_INPUT
    rZeroMeanPct   : REAL                      ;  // 全关位反馈均值（%） / 
    rZeroCalPct    : REAL                      ;  // 标定零点（%） / 
    rTolPct        : REAL                      ;  // 允许漂移（%） / 
END_VAR
VAR_OUTPUT
    rDriftPct      : REAL                      ;  // 漂移量（%，带符号） / 
    bOutOfTol      : BOOL                      ;  // 超允许漂移 / 
    rCompCmdPct    : REAL                      ;  // 建议补偿命令（%） / 
    rRatio         : REAL                      ;  // 漂移/容差倍数 / 
END_VAR
VAR
    rDr            : REAL                      ;  // 漂移 / 
END_VAR
VAR CONSTANT
    R153_VER : REAL := 1.0;  // 版本占位，防空段 / placeholder
END_VAR
rDr := rZeroMeanPct - rZeroCalPct;
rDriftPct := rDr;
bOutOfTol := ABS(rDr) > rTolPct;
rCompCmdPct := rZeroCalPct - rDr;
IF rTolPct > 0.001 THEN
    rRatio := ABS(rDr) / rTolPct;
ELSE
    rRatio := 0.0;
END_IF;
END_FUNCTION
