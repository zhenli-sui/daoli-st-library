(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvInvDerateLimit
 * 类型 (Type)           : FC（光伏逆变器温度降额与限功率取小）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 逆变器允许出力取三者的最小值：① 额定交流功率；
 *                         ② 按模块/机内温度线性降额后的能力；③ 电网调度下发的
 *                         限功率值。三者必须分别算出再取小，不能先取小再降额——
 *                         否则温度降额会作用在已被限功率的值上，双重打折。
 *                         现场价值：夏季午后机内 65℃ 时不降额会反复过温停机，
 *                         一次停机损失比降额出力大一个量级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NB/T 32004（并网逆变器
 *                         技术规范：降额运行与温度保护）与 GB/T 19964（有功
 *                         功率控制与限功率响应）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 降额曲线按"参考温度以下满出力、以上线性降至 0"的
 *                         单折线近似，系数由厂家曲线拟合给出；不做多点插值
 *                         （多点曲线请用 FC_DL_InterpLinearTable）。限功率值
 *                         ≤0 视为"未下发"，不参与取小。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRatedKw    : REAL ｜ 逆变器额定交流功率（kW）
// [IN   ] rTempC      : REAL ｜ 降额判据温度（℃；一般取机内功率模块温度）
// [IN   ] rRefTempC   : REAL ｜ 开始降额的参考温度（℃）
// [IN   ] rCoefPerK   : REAL ｜ 每升高 1K 的降额比例（如 0.02 表示 2%/K）
// [IN   ] rGridLimitKw: REAL ｜ 电网/调度限功率（kW）；≤0 表示未下发
// [OUT  ] rAllowedKw  : REAL ｜ 允许出力（kW）
// [OUT  ] nReason     : INT  ｜ 0=额定 1=温度降额 2=调度限功率 3=两者同时
// [OUT  ] bValid      : BOOL ｜ 入参合法（额定>0、参考温度与系数不倒置）
// 调用示例 / usage: FC_DL_PvInvDerateLimit(rRatedKw := 100.0, rTempC := 65.0,
//   rRefTempC := 45.0, rCoefPerK := 0.02, rGridLimitKw := 80.0,
//   rAllowedKw => rAllow, nReason => nWhy, bValid => bOk);
// 扫描周期 / scan:   纯函数；建议 1s 调用一次，输出再做 5~10s 斜率限幅后下发
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvInvDerateLimit : INT
VAR_INPUT
    rRatedKw     : REAL;
    rTempC       : REAL;
    rRefTempC    : REAL;
    rCoefPerK    : REAL;
    rGridLimitKw : REAL;
END_VAR
VAR_OUTPUT
    rAllowedKw : REAL;
    nReason    : INT;
    bValid     : BOOL;
END_VAR
VAR
    rTherm   : REAL;
    rAllow   : REAL;
    bTempOn  : BOOL;
    bGridOn  : BOOL;
END_VAR

FC_DL_PvInvDerateLimit := 0;
rAllowedKw := 0.0;
nReason := 0;
bValid := FALSE;

IF (rRatedKw > 0.0) AND (rCoefPerK >= 0.0) AND (rRefTempC > -50.0) THEN
    bValid := TRUE;

    (* 1) 温度降额能力：参考温度以下满出力，以上按系数线性下降，最低到 0 *)
    IF (rTempC <= rRefTempC) OR (rCoefPerK = 0.0) THEN
        rTherm := rRatedKw;
        bTempOn := FALSE;
    ELSE
        rTherm := rRatedKw * (1.0 - rCoefPerK * (rTempC - rRefTempC));
        IF rTherm < 0.0 THEN
            rTherm := 0.0;
        END_IF
        IF rTherm > rRatedKw THEN
            rTherm := rRatedKw;
        END_IF
        bTempOn := (rTherm < rRatedKw);
    END_IF

    (* 2) 调度限功率：只在其小于当前能力时生效 *)
    bGridOn := (rGridLimitKw > 0.0) AND (rGridLimitKw < rTherm);

    rAllow := rTherm;
    IF bGridOn THEN
        rAllow := rGridLimitKw;
    END_IF

    rAllowedKw := rAllow;

    IF bTempOn AND bGridOn THEN
        nReason := 3;
    ELSIF bTempOn THEN
        nReason := 1;
    ELSIF bGridOn THEN
        nReason := 2;
    ELSE
        nReason := 0;
    END_IF
END_IF

END_FUNCTION
