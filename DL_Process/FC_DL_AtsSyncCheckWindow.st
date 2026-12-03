(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AtsSyncCheckWindow
 * 类型 (Type)           : FC（准同期三条件窗口判定）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 母联/备自投在两侧均有压时必须准同期合闸，判据是三项同时满足：
 *                         压差、频差、相角差。本件三项分别给出实际值与是否达标，
 *                         并把相角差折算到 −180..+180 的最近方向，避免 359°与 1°
 *                         被判成差 358°的经典错误。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 15945（电力系统频率偏差）
 *                         与 DL/T 5153（同期合闸压差/频差/相角差允许值）条文
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : 相角输入为 0..360 度（任一基准），本件自行规整；频率单位 Hz；
 *                         任一门槛 ≤0 时该条件按不限制处理（bParamWarn 置位提醒）。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rUa       : REAL ｜ 侧 A 电压
// [IN   ] rUb       : REAL ｜ 侧 B 电压
// [IN   ] rFa       : REAL ｜ 侧 A 频率（Hz）
// [IN   ] rFb       : REAL ｜ 侧 B 频率（Hz）
// [IN   ] rAngA     : REAL ｜ 侧 A 相角（度，0..360）
// [IN   ] rAngB     : REAL ｜ 侧 B 相角（度，0..360）
// [IN   ] rMaxDvPct : REAL ｜ 允许压差（占较高侧百分比，如 10）
// [IN   ] rMaxDfHz  : REAL ｜ 允许频差（Hz，如 0.3）
// [IN   ] rMaxDang  : REAL ｜ 允许相角差（度，如 10）
// [OUT  ] rDvPct    : REAL ｜ 实际压差百分比
// [OUT  ] rDfHz     : REAL ｜ 实际频差（取绝对值）
// [OUT  ] rDang     : REAL ｜ 实际相角差（−180..+180）
// [OUT  ] bVoltOk   : BOOL ｜ 压差合格
// [OUT  ] bFreqOk   : BOOL ｜ 频差合格
// [OUT  ] bAngOk    : BOOL ｜ 相角差合格
// [OUT  ] bSyncOk   : BOOL ｜ 三项同时合格（可合闸）
// [OUT  ] bParamWarn: BOOL ｜ 门槛配置可疑或输入非法
// 计算口径 / formula: dv = |Ua−Ub| / max(Ua,Ub) × 100；dang 规整到 (−180, 180]
// 调用示例 / usage: FC_DL_AtsSyncCheckWindow(rUa := rUA, rUb := rUB, rFa := rFA, rFb := rFB,
//   rAngA := rPA, rAngB := rPB, rMaxDvPct := 10.0, rMaxDfHz := 0.3, rMaxDang := 10.0,
//   rDvPct => rDv, rDfHz => rDf, rDang => rDa, bSyncOk => bSync, bParamWarn => bWarn);
//   IF bSync THEN 允许合母联 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；合闸前每周期调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AtsSyncCheckWindow : INT
VAR_INPUT
    rUa       : REAL;
    rUb       : REAL;
    rFa       : REAL;
    rFb       : REAL;
    rAngA     : REAL;
    rAngB     : REAL;
    rMaxDvPct : REAL;
    rMaxDfHz  : REAL;
    rMaxDang  : REAL;
END_VAR
VAR_OUTPUT
    rDvPct     : REAL;
    rDfHz      : REAL;
    rDang      : REAL;
    bVoltOk    : BOOL;
    bFreqOk    : BOOL;
    bAngOk     : BOOL;
    bSyncOk    : BOOL;
    bParamWarn : BOOL;
END_VAR
VAR
    rHi   : REAL;
    rLo   : REAL;
    rDt   : REAL;
    rDa   : REAL;
    bV    : BOOL;
    bF    : BOOL;
    bA    : BOOL;
END_VAR

FC_DL_AtsSyncCheckWindow := 0;
rDvPct := 0.0;
rDfHz := 0.0;
rDang := 0.0;
bVoltOk := FALSE;
bFreqOk := FALSE;
bAngOk := FALSE;
bSyncOk := FALSE;
bParamWarn := FALSE;

IF (rUa <= 0.0) OR (rUb <= 0.0) OR (rFa <= 0.0) OR (rFb <= 0.0) THEN
    bParamWarn := TRUE;                        (* 任一侧无压/无频，不适用准同期 *)
    FC_DL_AtsSyncCheckWindow := -1;
    RETURN;
END_IF;

(* 相角差规整到 (−180, 180] *)
rDa := rAngB - rAngA;
WHILE rDa > 180.0 DO
    rDa := rDa - 360.0;
END_WHILE;
WHILE rDa <= -180.0 DO
    rDa := rDa + 360.0;
END_WHILE;
rDang := rDa;

(* 压差按较高侧为基准，避免低压侧小压差被判成大比例 *)
rHi := rUa;
rLo := rUb;
IF rUb > rUa THEN
    rHi := rUb;
    rLo := rUa;
END_IF;
rDvPct := (rHi - rLo) / rHi * 100.0;

rDt := rFb - rFa;
IF rDt < 0.0 THEN
    rDt := -rDt;
END_IF;
rDfHz := rDt;

bV := FALSE;
bF := FALSE;
bA := FALSE;

IF rMaxDvPct <= 0.0 THEN
    bV := TRUE;
    bParamWarn := TRUE;
ELSE
    IF rDvPct <= rMaxDvPct THEN
        bV := TRUE;
    END_IF;
END_IF;

IF rMaxDfHz <= 0.0 THEN
    bF := TRUE;
    bParamWarn := TRUE;
ELSE
    IF rDfHz <= rMaxDfHz THEN
        bF := TRUE;
    END_IF;
END_IF;

IF rMaxDang <= 0.0 THEN
    bA := TRUE;
    bParamWarn := TRUE;
ELSE
    IF ABS(rDang) <= rMaxDang THEN
        bA := TRUE;
    END_IF;
END_IF;

bVoltOk := bV;
bFreqOk := bF;
bAngOk := bA;
bSyncOk := bV AND bF AND bA;

IF bSyncOk THEN
    FC_DL_AtsSyncCheckWindow := 1;
END_IF;
END_FUNCTION
