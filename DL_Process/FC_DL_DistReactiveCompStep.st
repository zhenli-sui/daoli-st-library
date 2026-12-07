(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistReactiveCompStep
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·无功补偿
 * 功能 (Function)       :
 *   无功补偿投切级数：按目标功率因数算缺额无功，再按单组容量折算级数。
 *   缺额 Q = P×(tanφ_目标 − tanφ_当前)，注意符号：当前功率因数高于目标时缺额为负，
 *   此时应切除而不是投入，否则会过补偿导致电压抬高、容性无功倒送。
 *   投切次数做日限：电容器组每天投切超过 20 次寿命骤降（涌流与触头烧蚀），
 *   所以 bLocked 一旦为真就停止动作，宁可功率因数不达标也不许频繁投切。
 *   级数取整方向为“向零取整”：宁可欠补不可过补，过补的容性无功会被电网罚款。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；GB 50052 第 5 章（无功补偿）、GB/T 14549、DL/T 604（低压无功补偿装置）、电容器投切次数寿命（DL/T 604 第 6 章）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；P 或步长非正返回 FALSE；缺额为负表示需切除
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fP_kw         : REAL                     ｜ 有功功率 kW
// [IN  ] fQ_kvar       : REAL                     ｜ 当前无功 kvar（感性为正）
// [IN  ] fPfTarget     : REAL                     ｜ 目标功率因数（0.90~0.99）
// [IN  ] fStepKvar     : REAL                     ｜ 单组容量 kvar
// [IN  ] nOpsToday     : INT                      ｜ 今日已投切次数
// [IN  ] nOpsLimit     : INT                      ｜ 日投切次数上限（典型 20）
// [OUT ] nSteps        : INT                      ｜ 应投组数（负=应切除）
// [OUT ] fQneed_kvar   : REAL                     ｜ 缺额无功 kvar（正=需投入）
// [OUT ] fPfAfter      : REAL                     ｜ 动作后预计功率因数
// [OUT ] bLocked       : BOOL                     ｜ 已达投切次数上限，禁止动作
// 计算口径 / formula: Qneed=P×(tanφt−tanφ0)；n=trunc(Qneed/step)；pf'=cos(atan((Q−n·step)/P))
// 调用示例 / usage:
//   bOk := FC_DL_DistReactiveCompStep(fP_kw := 500.0, fQ_kvar := 380.0,
//            fPfTarget := 0.95, fStepKvar := 25.0, nOpsToday := 8, nOpsLimit := 20,
//            nSteps => nS, fQneed_kvar => fQn, fPfAfter => fPf, bLocked => bL);
//   // 当前 pf = 500/√(500²+380²) = 0.796 → tanφ0 = 0.76；tanφt = 0.329
//   // Qneed = 500×(0.329−0.76) = −215.5 kvar → 切除 8 组（trunc 向零）；
//   // 切除后 Q = 380−200 = 180 → pf' = 0.94，仍略欠补，但不许过补
// 扫描周期 / scan:  每 10~60 s 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistReactiveCompStep : BOOL
VAR_INPUT
    fP_kw          : REAL;
    fQ_kvar        : REAL;
    fPfTarget      : REAL;
    fStepKvar      : REAL;
    nOpsToday      : INT;
    nOpsLimit      : INT;
END_VAR
VAR_OUTPUT
    nSteps         : INT;
    fQneed_kvar    : REAL;
    fPfAfter       : REAL;
    bLocked        : BOOL;
END_VAR
VAR
    fTan0          : REAL;
    fTant          : REAL;
    fQn            : REAL;
    fN             : REAL;
    fQa            : REAL;
END_VAR
FC_DL_DistReactiveCompStep := FALSE;
nSteps := 0; fQneed_kvar := 0.0; fPfAfter := 0.0; bLocked := FALSE;

// 段 1｜输入域
IF (fP_kw <= 0.0) OR (fStepKvar <= 0.0) THEN
    RETURN;
END_IF;
IF (fPfTarget <= 0.5) OR (fPfTarget >= 1.0) THEN
    RETURN;
END_IF;
IF (nOpsLimit < 1) OR (nOpsToday < 0) THEN
    RETURN;
END_IF;

// 段 2｜投切次数锁：到限即冻结，宁可欠补也不频繁投切
IF nOpsToday >= nOpsLimit THEN
    bLocked := TRUE;
    FC_DL_DistReactiveCompStep := TRUE;
    RETURN;
END_IF;

// 段 3｜tanφ 折算（Q/P 直接给 tanφ，避免 acos 的象限问题）
fTan0 := fQ_kvar / fP_kw;
fTant := SQRT(1.0 - fPfTarget * fPfTarget) / fPfTarget;

// 段 4｜缺额与组数（向零取整：欠补优于过补）
fQn := fP_kw * (fTant - fTan0);
fQneed_kvar := fQn;
fN := fQn / fStepKvar;
// 向零取整：先减 0.5 再取整，避免 REAL_TO_INT 舍入把 8.6 抬成 9（过补）
IF fN >= 0.0 THEN
    nSteps := REAL_TO_INT(fN - 0.5);
ELSE
    nSteps := -REAL_TO_INT(-fN - 0.5);
END_IF;
IF nSteps > 40 THEN
    nSteps := 40;
END_IF;
IF nSteps < -40 THEN
    nSteps := -40;
END_IF;

// 段 5｜动作后功率因数
fQa := fQ_kvar + INT_TO_REAL(nSteps) * fStepKvar;   // nSteps 为负表示切除，故用加
fPfAfter := fP_kw / SQRT(fP_kw * fP_kw + fQa * fQa);
FC_DL_DistReactiveCompStep := TRUE;
END_FUNCTION
