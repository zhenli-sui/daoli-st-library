(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorAirLeakDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   气动执行器气室漏气：实测充气时间与理想绝热充气时间对比，超时率作为漏气指征（无流量计时可用）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；理想时间按等温充气 t=60*V*Δp/Qn 估算，仅在同一气源压力下可比
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rVolL          : REAL                     ｜ 气室容积（L）
// [IN  ] rDpBar         : REAL                     ｜ 充气压差（bar）
// [IN  ] rQnNlMin       : REAL                     ｜ 供气流量（NL/min）
// [IN  ] rTactS         : REAL                     ｜ 实测充气时间（s）
// [IN  ] rWarnPct       : REAL                     ｜ 允许超时率（%）
// [OUT ] rTtheorS       : REAL                     ｜ 理论充气时间（s）
// [OUT ] rOverPct       : REAL                     ｜ 超时率（%）
// [OUT ] bLeak          : BOOL                     ｜ 判漏气
// [OUT ] rLeakRatePct   : REAL                     ｜ 等效泄漏占比（%）
// [LOC ] rQn            : REAL                     ｜ 流量钳位
// [LOC ] rTh            : REAL                     ｜ 理论时间
// [LOC ] rOver          : REAL                     ｜ 超时率
// 计算口径 / formula:
//   t_th=60*V*Δp/Qn；over=(t_act-t_th)/t_th*100；leak=over/(100+over)*100
// 调用示例 / usage:
//   r := FC_DL_ActuatorAirLeakDiag(rVolL := 2.0, rDpBar := 5.0, rQnNlMin := 100.0,
//                rTactS := 8.4, rWarnPct := 20.0, rTtheorS => 6.0,
//                rOverPct => 40.0, bLeak => TRUE, rLeakRatePct => 28.5714);
//   // 理论 6 s，实测 8.4 s → 超时 40%，等效泄漏 28.6% 判漏气 → rTtheorS=6.0；rOverPct=40.0；bLeak=TRUE；rLeakRatePct=28.5714
// 扫描周期 / scan:  每次开/关动作时测一次；连续 3 次超 20% 才判漏，避免供气压波动误报
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ActuatorAirLeakDiag : BOOL
VAR_INPUT
    rVolL          : REAL                      ;  // 气室容积（L） / 
    rDpBar         : REAL                      ;  // 充气压差（bar） / 
    rQnNlMin       : REAL                      ;  // 供气流量（NL/min） / 
    rTactS         : REAL                      ;  // 实测充气时间（s） / 
    rWarnPct       : REAL                      ;  // 允许超时率（%） / 
END_VAR
VAR_OUTPUT
    rTtheorS       : REAL                      ;  // 理论充气时间（s） / 
    rOverPct       : REAL                      ;  // 超时率（%） / 
    bLeak          : BOOL                      ;  // 判漏气 / 
    rLeakRatePct   : REAL                      ;  // 等效泄漏占比（%） / 
END_VAR
VAR
    rQn            : REAL                      ;  // 流量钳位 / 
    rTh            : REAL                      ;  // 理论时间 / 
    rOver          : REAL                      ;  // 超时率 / 
END_VAR
VAR CONSTANT
    QN_MIN                    : REAL     := 0.1              ;  // 流量下限防除零 / min flow
    T_MIN                     : REAL     := 0.05             ;  // 理论时间下限 / min time
END_VAR
rQn := rQnNlMin;
IF rQn < QN_MIN THEN
    rQn := QN_MIN;
END_IF;
rTh := 60.0 * rVolL * rDpBar / rQn;
IF rTh < T_MIN THEN
    rTh := T_MIN;
END_IF;
rTtheorS := rTh;
rOver := 100.0 * (rTactS - rTh) / rTh;
rOverPct := rOver;
bLeak := rOver > rWarnPct;
IF rOver > -100.0 THEN
    rLeakRatePct := 100.0 * rOver / (100.0 + rOver);
ELSE
    rLeakRatePct := 0.0;
END_IF;
END_FUNCTION
