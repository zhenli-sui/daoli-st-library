(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrowingDegreeDays
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业生育期
 * 功能 (Function)       : 有效积温 GDD 与生育期进度。GDD 用日最高/最低温的均值减
 *                         基点温度，并把上限截断（超过作物上限温度的部分不计）。三处
 *                         必须做对：① 上限截断——夏季白天 38℃ 按均值算会把积温虚高
 *                         20% 以上，预测花期整体提前；② 基点温度按作物给，番茄 10℃、
 *                         黄瓜 12℃、叶菜 5℃，用错一个数整个生育期模型就废；③ 最小值
 *                         不低于 0，否则一次倒春寒会把累计值倒扣回去，模型"后退"。
 *                         本件同时给出进度百分比与剩余天数估算，便于育苗排产。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GDD = max(0, (Tmax+Tmin)/2 − Tbase)
 *                         与上限截断（capped GDD）通行定义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 三温均 ℃；nGddTarget 为品种从定植到成熟所需积温（℃·d）。
 *                         日均温低于基点时 bStalled 置位（作物停止发育，不是"进度慢"）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempMaxC   : REAL ｜ 日最高温 ℃
// [IN   ] rTempMinC   : REAL ｜ 日最低温 ℃
// [IN   ] rTempBaseC  : REAL ｜ 基点温度 ℃
// [IN   ] rTempCapC   : REAL ｜ 上限温度 ℃（超过部分不计）
// [IN   ] nGddAccPrev : INT  ｜ 此前累计积温 ℃·d
// [IN   ] nGddTarget  : INT  ｜ 全生育期所需积温 ℃·d
// [OUT  ] nGddDay     : INT  ｜ 当日积温
// [OUT  ] nGddAcc     : INT  ｜ 累计积温
// [OUT  ] rProgressPct: REAL ｜ 生育期进度 %
// [OUT  ] nDaysLeft   : INT  ｜ 剩余天数估算（按当日积温外推）
// [OUT  ] bStalled    : BOOL ｜ 当日积温为 0（低于基点）
// [OUT  ] bBad        : BOOL ｜ 参数非法
// [RET  ] 当日积温    : INT
// 计算口径 / formula: 有效均温 = min((Tmax+Tmin)/2, Tcap)；GDD = max(0, 有效均温 − Tbase)
// 调用示例 / usage: n := FC_DL_GrowingDegreeDays(rTempMaxC := 28.0, rTempMinC := 16.0,
//   rTempBaseC := 10.0, rTempCapC := 30.0, nGddAccPrev := 420, nGddTarget := 900,
//   nGddDay => nDay, nGddAcc => nAcc, rProgressPct => rPct, nDaysLeft => nLeft,
//   bStalled => bSt, bBad => bBd);
// 扫描周期 / scan:  每日结算一次；FC 无状态，累计值由上层保持
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL/INT 转换显式
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrowingDegreeDays : INT
VAR_INPUT
    rTempMaxC   : REAL;
    rTempMinC   : REAL;
    rTempBaseC  : REAL := 10.0;
    rTempCapC   : REAL := 30.0;
    nGddAccPrev : INT := 0;
    nGddTarget  : INT := 1;
END_VAR
VAR_OUTPUT
    nGddDay     : INT;
    nGddAcc     : INT;
    rProgressPct: REAL;
    nDaysLeft   : INT;
    bStalled    : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rMean  : REAL;
    rEff   : REAL;
    nDay   : INT;
END_VAR

FC_DL_GrowingDegreeDays := 0;
nGddDay := 0;
nGddAcc := nGddAccPrev;
rProgressPct := 0.0;
nDaysLeft := 0;
bStalled := FALSE;
bBad := FALSE;

IF (rTempMaxC < rTempMinC) OR (rTempBaseC < -10.0) OR (rTempBaseC > 30.0)
   OR (rTempCapC <= rTempBaseC) OR (nGddAccPrev < 0) OR (nGddTarget <= 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 上限按各温分别截断（capped GDD 标准做法），不是对均值截断
rMean := (MIN(rTempMaxC, rTempCapC) + MIN(rTempMinC, rTempCapC)) / 2.0;
rEff := rMean;

rEff := rEff - rTempBaseC;
IF rEff <= 0.0 THEN
    rEff := 0.0;
    bStalled := TRUE;      // 低于基点：作物停止发育，累计不倒扣
END_IF;

nDay := REAL_TO_INT(rEff);
nGddDay := nDay;
nGddAcc := nGddAccPrev + nDay;

rProgressPct := INT_TO_REAL(nGddAcc) * 100.0 / INT_TO_REAL(nGddTarget);
IF rProgressPct > 100.0 THEN
    rProgressPct := 100.0;
END_IF;

IF nGddAcc >= nGddTarget THEN
    nDaysLeft := 0;
ELSIF nDay > 0 THEN
    nDaysLeft := (nGddTarget - nGddAcc) / nDay;
    IF ((nGddTarget - nGddAcc) MOD nDay) <> 0 THEN
        nDaysLeft := nDaysLeft + 1;
    END_IF;
ELSE
    nDaysLeft := -1;      // 无法外推（当前停滞）
END_IF;

FC_DL_GrowingDegreeDays := nDay;
END_FUNCTION
