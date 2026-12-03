(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PwmDutyOutput
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 软件 PWM 占空输出（加热棒/比例阀/直流电机的周期开关驱动），
 *                         把 0..1 连续量转成继电器/固态继电器可执行的开关序列
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开定义 pulse-width modulation 时基累加法（占空比=导通时间/
 *                         周期，载波由累加器溢出产生）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 时间用 fTsS 累加，不使用平台时钟，
 *                         扫描周期抖动会带来载波误差（<=1 拍）
 * 接口约定 (Contract)   : fDuty 钳位 0..1；fPeriodS<=0 时按 1s 兜底；bEnable 下降沿清
 *                         累加器并强制关断（安全侧）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PwmDutyOutput
VAR_INPUT
    bEnable  : BOOL;
    fDuty    : LREAL;       (* 占空 0..1 *)
    fPeriodS : LREAL;       (* 载波周期 [s]，典型 2.0（固态继电器） *)
    fTsS     : LREAL;
END_VAR
VAR_OUTPUT
    bOut     : BOOL;        (* 开关输出 *)
    fDutyAct : LREAL;       (* 实际生效占空（钳位后，诊断） *)
    fPhase   : LREAL;       (* 载波相位 0..1（诊断） *)
END_VAR
VAR
    fAcc   : LREAL;
    fPer   : LREAL;
    fTs    : LREAL;
    fOnT   : LREAL;
    bWasEn : BOOL;
END_VAR

fTs := fTsS;
IF fTs <= 0.0 THEN
    fTs := 0.001;
END_IF;
fPer := fPeriodS;
IF fPer <= 0.0 THEN
    fPer := 1.0;
END_IF;

IF (NOT bEnable) THEN
    fAcc := 0.0;
    bOut := FALSE;
    fDutyAct := 0.0;
    fPhase := 0.0;
    bWasEn := FALSE;
    RETURN;
END_IF;

IF NOT bWasEn THEN
    fAcc := 0.0;               (* 使能上升沿对齐相位，避免首发长导通 *)
    bWasEn := TRUE;
END_IF;

fDutyAct := fDuty;
IF fDutyAct < 0.0 THEN
    fDutyAct := 0.0;
ELSIF fDutyAct > 1.0 THEN
    fDutyAct := 1.0;
END_IF;

fAcc := fAcc + fTs;
WHILE fAcc >= fPer DO
    fAcc := fAcc - fPer;
END_WHILE;

fOnT := fDutyAct * fPer;
fPhase := fAcc / fPer;
bOut := fAcc < fOnT;
END_FUNCTION_BLOCK
