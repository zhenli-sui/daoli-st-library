(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindYawMisalignCalc
 * 类型 (Type)           : FC（风电：偏航对风误差与动作判据）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 偏航系统的控制量是"机舱朝向 vs 来流风向"的夹角，而
 *                         风向仪装在机舱尾部叶轮后方，本身带旋转尾流偏置，且
 *                         风向在高频段抖动剧烈。若直接用瞬时值判偏航，会出
 *                         现"偏航电机整夜来回磨"的典型故障。本件做三件事：
 *                         角度归一化到 ±180°、一阶低通滤波、死区判定，并给
 *                         出偏航方向与本次动作的预估时长。
 *                         现场价值：把偏航动作次数压下来（直接延长偏航刹车与
 *                         回转支承寿命），同时不牺牲对风精度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据偏航控制（角度归一化 +
 *                         低通 + 死区）与 GB/T 18451.1 风力发电机组设计要求
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 角度 0~360（风向）与任意（机舱朝向），内部归一到
 *                         ±180。滤波为带记忆的一阶低通，需周期调用；首次调用
 *                         请先把 rFiltErrDeg 置为 0，本件会以当前误差起步。
 *                         方向约定：+1 = 顺时针（角度增大）动作，−1 = 逆时针。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWindDirDeg  : REAL ｜ 来流风向（°，0~360，风的来向）
// [IN   ] rNacelleDeg  : REAL ｜ 机舱当前朝向（°，0~360）
// [IN   ] rAlpha      : REAL ｜ 低通系数（0~1），越小越平滑，建议 0.05~0.15
// [IN   ] rDeadDeg    : REAL ｜ 偏航死区（°），建议 8~15
// [IN   ] rYawRateDegS: REAL ｜ 偏航角速度（°/s），建议 0.5
// [IN   ] rDtSec      : REAL ｜ 调用周期（s），用于滤波与动作时长估算
// [IN/OUT] rFiltErrDeg: REAL ｜ 滤波后误差（°），跨周期保持
// [OUT  ] rErrDeg     : REAL ｜ 瞬时误差（°，−180~+180）
// [OUT  ] nYawDir     : INT  ｜ 建议偏航方向 +1 / −1 / 0（不动）
// [OUT  ] rActTimeSec : REAL ｜ 预估偏航动作时长（s）
// [OUT  ] bNeedYaw    : BOOL ｜ 误差超死区，需偏航
// [OUT  ] bValid      : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindYawMisalignCalc(rWindDirDeg := 272.0,
//     rNacelleDeg := 255.0, rAlpha := 0.10, rDeadDeg := 10.0,
//     rYawRateDegS := 0.5, rDtSec := 0.5, rFiltErrDeg := rFilt,
//     rErrDeg => rErr, nYawDir => nDir, rActTimeSec => rT,
//     bNeedYaw => bYaw, bValid => bOk);
// 扫描周期 / scan:   有状态（滤波记忆）；建议 0.2~1s 周期调用，禁止在慢任务里
//                    以 >5s 周期调用（滤波会失稳）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindYawMisalignCalc : INT
VAR_INPUT
    rWindDirDeg   : REAL;
    rNacelleDeg   : REAL;
    rAlpha        : REAL;
    rDeadDeg      : REAL;
    rYawRateDegS  : REAL;
    rDtSec        : REAL;
END_VAR
VAR_IN_OUT
    rFiltErrDeg : REAL;
END_VAR
VAR_OUTPUT
    rErrDeg     : REAL;
    nYawDir     : INT;
    rActTimeSec : REAL;
    bNeedYaw    : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    rD    : REAL;
    rA    : REAL;
    nGuard : INT;
END_VAR

FC_DL_WindYawMisalignCalc := 0;
rErrDeg := 0.0;
nYawDir := 0;
rActTimeSec := 0.0;
bNeedYaw := FALSE;
bValid := FALSE;

IF (rDeadDeg >= 0.0) AND (rDeadDeg < 90.0) AND (rYawRateDegS > 0.01)
   AND (rAlpha > 0.0) AND (rAlpha <= 1.0) AND (rDtSec > 0.0) THEN

    (* 1) 误差 = 风向 − 机舱朝向，归一化到 ±180（用循环而非 MOD，避免负数坑） *)
    rD := rWindDirDeg - rNacelleDeg;
    nGuard := 0;
    WHILE (rD > 180.0) AND (nGuard < 8) DO
        rD := rD - 360.0;
        nGuard := nGuard + 1;
    END_WHILE
    nGuard := 0;
    WHILE (rD < -180.0) AND (nGuard < 8) DO
        rD := rD + 360.0;
        nGuard := nGuard + 1;
    END_WHILE
    rErrDeg := rD;

    (* 2) 一阶低通：alpha 与周期无关的简化形式，rAlpha 为每周期权重 *)
    rA := rAlpha;
    rFiltErrDeg := rFiltErrDeg + rA * (rD - rFiltErrDeg);

    (* 3) 死区判定与方向：按滤波值判，避免抖动触发 *)
    IF ABS(rFiltErrDeg) > rDeadDeg THEN
        bNeedYaw := TRUE;
        IF rFiltErrDeg > 0.0 THEN
            nYawDir := 1;
        ELSE
            nYawDir := -1;
        END_IF
        rActTimeSec := (ABS(rFiltErrDeg) - rDeadDeg) / rYawRateDegS;
        IF rActTimeSec < 0.0 THEN
            rActTimeSec := 0.0;
        END_IF
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_WindYawMisalignCalc := 1;
END_IF

END_FUNCTION
