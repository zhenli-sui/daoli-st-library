(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveDeadbandDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   由升/降两个方向「阀位开始跟随」的命令转折点求死区宽度，把死区从粘滞中独立出来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；转折点由命令微增而阀位无响应确定，两者之差即死区（Åström 三参数之一）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTurnUpPct     : REAL                     ｜ 上行起始响应命令（%）
// [IN  ] rTurnDownPct   : REAL                     ｜ 下行起始响应命令（%）
// [IN  ] rLimitPct      : REAL                     ｜ 允许死区（%）
// [OUT ] rDeadbandPct   : REAL                     ｜ 死区宽度（%）
// [OUT ] bOutOfSpec     : BOOL                     ｜ 超允许死区
// [OUT ] rCenterPct     : REAL                     ｜ 死区中心命令（%）
// [LOC ] rDb            : REAL                     ｜ 死区
// 计算口径 / formula:
//   db=|turn_up-turn_down|；center=(turn_up+turn_down)/2；db>limit 判超差
// 调用示例 / usage:
//   r := FC_DL_ValveDeadbandDiag(rTurnUpPct := 30.6, rTurnDownPct := 29.4, rLimitPct := 0.8,
//                rDeadbandPct => 1.2, bOutOfSpec => TRUE, rCenterPct => 30.0);
//   // 死区 1.2%，中心 30%，超 0.8 允许值 → rDeadbandPct=1.2；bOutOfSpec=TRUE；rCenterPct=30.0
// 扫描周期 / scan:  每次死区试验后一次；本函数不含时间维，不替代响应时间诊断
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveDeadbandDiag : BOOL
VAR_INPUT
    rTurnUpPct     : REAL                      ;  // 上行起始响应命令（%） / 
    rTurnDownPct   : REAL                      ;  // 下行起始响应命令（%） / 
    rLimitPct      : REAL                      ;  // 允许死区（%） / 
END_VAR
VAR_OUTPUT
    rDeadbandPct   : REAL                      ;  // 死区宽度（%） / 
    bOutOfSpec     : BOOL                      ;  // 超允许死区 / 
    rCenterPct     : REAL                      ;  // 死区中心命令（%） / 
END_VAR
VAR
    rDb            : REAL                      ;  // 死区 / 
END_VAR
VAR CONSTANT
    R153_VER : REAL := 1.0;  // 版本占位，防空段 / placeholder
END_VAR
rDb := ABS(rTurnUpPct - rTurnDownPct);
rDeadbandPct := rDb;
rCenterPct := (rTurnUpPct + rTurnDownPct) / 2.0;
bOutOfSpec := rDb > rLimitPct;
END_FUNCTION
