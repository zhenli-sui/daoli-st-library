(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialTimestamp48WrapDiff
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·时间戳回绕
 * 功能 (Function)       :
 *   48 位微秒时间戳的差值计算与 2^48 回绕处理（约 8.9 年一绕）。
 *   时间戳拆成 3 个 16 位字（Hi/Mid/Lo）传入，用借位链做差：
 *     dLo = NowLo − PrevLo，负则 +65536 并向 Mid 借 1；Mid、Hi 同理
 *     Hi 借位后变负则 +65536，判为发生回绕
 *   为什么不用 DWORD 或 REAL 直接相减：DWORD 在部分平台与 INT 同宽（16 位），REAL 只有
 *   24 位尾数，表示 2^48 微秒时分辨率降到约 16 s，短间隔差值会被抹平；16 位字借位链
 *   是唯一在 16/32/64 位平台上都能逐位精确的做法。
 *   输出精度：间隔 17 s 内精确到 1 µs；1 h 量级约 ±0.3 ms（仍受 REAL 尾数限制）；
 *   超过 71.6 min（Hi 差 ≥1）时置 bTooFar 并输出 0，请改用秒级计时器取差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEEE 1588-2019（PTP 时间戳格式与 48 位秒域）、IEC 61131-3 第 2 版 6.5.1（整型运算与借位）、IEC 60870-5-4（时标编码）、GB/T 26831（社区能源计量抄收系统协议）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算差，不做时钟同步；任一字越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPrevHi       : INT                      ｜ 上次时标高 16 位（0..65535）
// [IN  ] nPrevMid      : INT                      ｜ 上次时标中 16 位（0..65535）
// [IN  ] nPrevLo       : INT                      ｜ 上次时标低 16 位（0..65535）
// [IN  ] nNowHi        : INT                      ｜ 本次时标高 16 位（0..65535）
// [IN  ] nNowMid       : INT                      ｜ 本次时标中 16 位（0..65535）
// [IN  ] nNowLo        : INT                      ｜ 本次时标低 16 位（0..65535）
// [OUT ] fDeltaUs      : REAL                     ｜ 时间差 µs（bTooFar 时为 0）
// [OUT ] fDeltaS       : REAL                     ｜ 时间差 s
// [OUT ] bWrapped      : BOOL                     ｜ 本次跨过 2^48 回绕点
// [OUT ] bTooFar       : BOOL                     ｜ 间隔超过 71.6 min，未给出数值
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Δ = (Now − Prev) mod 2^48（16 位字借位链）；Δ_Hi>0 视为超范围
// 调用示例 / usage:
//   bOk := FC_DL_SerialTimestamp48WrapDiff(nPrevHi := 65535, nPrevMid := 65535, nPrevLo := 0,
//            nNowHi := 0, nNowMid := 1, nNowLo := 0, fDeltaUs => fU, fDeltaS => fS,
//            bWrapped => bW, bTooFar => bT, bOk => bV);
//   // 上次距顶 65536 µs，本次自 0 起 65536 µs → Δ = 131072 µs，bWrapped = TRUE
// 扫描周期 / scan:  每收到带时标的帧调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialTimestamp48WrapDiff : BOOL
VAR_INPUT
    nPrevHi        : INT;
    nPrevMid       : INT;
    nPrevLo        : INT;
    nNowHi         : INT;
    nNowMid        : INT;
    nNowLo         : INT;
END_VAR
VAR_OUTPUT
    fDeltaUs       : REAL;
    fDeltaS        : REAL;
    bWrapped       : BOOL;
    bTooFar        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    dLo            : INT;
    dMid           : INT;
    dHi            : INT;
    c1             : INT;
    c2             : INT;
END_VAR
bOk := FALSE; fDeltaUs := 0.0; fDeltaS := 0.0; bWrapped := FALSE; bTooFar := FALSE;
IF (nPrevHi < 0) OR (nPrevHi > 65535) OR (nPrevMid < 0) OR (nPrevMid > 65535) OR (nPrevLo < 0) OR (nPrevLo > 65535) THEN
    FC_DL_SerialTimestamp48WrapDiff := FALSE;
    RETURN;
END_IF;
IF (nNowHi < 0) OR (nNowHi > 65535) OR (nNowMid < 0) OR (nNowMid > 65535) OR (nNowLo < 0) OR (nNowLo > 65535) THEN
    FC_DL_SerialTimestamp48WrapDiff := FALSE;
    RETURN;
END_IF;

// 段 1｜借位链：低 → 中 → 高
c1 := 0;
dLo := nNowLo - nPrevLo;
IF dLo < 0 THEN
    dLo := dLo + 65536;
    c1 := 1;
END_IF;

c2 := 0;
dMid := nNowMid - nPrevMid - c1;
IF dMid < 0 THEN
    dMid := dMid + 65536;
    c2 := 1;
END_IF;

dHi := nNowHi - nPrevHi - c2;
IF dHi < 0 THEN
    dHi := dHi + 65536;
    bWrapped := TRUE;
END_IF;

// 段 2｜高字差非零说明间隔超过 2^32 µs（71.6 min），本件不给数
IF dHi > 0 THEN
    bTooFar := TRUE;
    fDeltaUs := 0.0;
    fDeltaS := 0.0;
    bOk := TRUE;
    FC_DL_SerialTimestamp48WrapDiff := bOk;
    RETURN;
END_IF;

// 段 3｜合成微秒与秒
fDeltaUs := INT_TO_REAL(dMid) * 65536.0 + INT_TO_REAL(dLo);
fDeltaS := fDeltaUs / 1000000.0;
bOk := TRUE;
FC_DL_SerialTimestamp48WrapDiff := bOk;
END_FUNCTION
