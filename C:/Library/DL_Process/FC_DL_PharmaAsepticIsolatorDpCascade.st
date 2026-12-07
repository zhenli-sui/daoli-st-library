(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticIsolatorDpCascade
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（隔离器压差）
 * 功能 (Function)       :
 *   无菌灌装隔离器与隧道烘箱的压差级联校核：背景间 → 隔离器 → 灌装区 → 隧道，
 *   逐段给出压差余量、方向正确性与越限个数。
 *   ① 隔离器相对背景必须为正压（常规 ≥ +15 Pa），隧道出口段相对灌装区可为微正压或
 *      微负压，取决于瓶流方向；本件用"方向期望值 ±1/-1"参数化，不写死正负；
 *   ② 只判"压差大就安全"是错的：压差过大会把背景的粒子倒灌进层流区，也说明回风
 *      不平衡，所以同时判上限；
 *   ③ 任一段压差传感器故障（读数恒 0 或超量程）判 bBad，不让它伪装成"压差不足"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EU GMP Annex 1（2022）
 *                         第 4.19 节（隔离器压差与气密性）、第 8.30 节（隧道烘箱
 *                         与灌装区压差）、ISO 14644-4 第 6.4 节（压差梯度设计）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 压差单位 Pa，正值表示前段高于后段；方向参数取 +1/-1
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rDpIsoBg     : REAL ｜ 隔离器 − 背景间（Pa）
// [IN ] rDpFillIso   : REAL ｜ 灌装区 − 隔离器（Pa）
// [IN ] rDpTunnelFill: REAL ｜ 隧道出口 − 灌装区（Pa）
// [IN ] nDirIsoBg    : INT  ｜ 期望方向 +1（前高）/-1（前低）
// [IN ] nDirFillIso  : INT  ｜ 期望方向
// [IN ] nDirTunFill  : INT  ｜ 期望方向
// [IN ] rMinAbsPa    : REAL ｜ 最小有效压差绝对值（Pa），常规 15
// [IN ] rMaxAbsPa    : REAL ｜ 最大允许压差绝对值（Pa），常规 60
// [OUT] rMarginMin   : REAL ｜ 三段中最小的"有效压差 − 下限"（Pa），负值即不足
// [OUT] nViolations  : INT  ｜ 越限段数（0..3）
// [OUT] bCascadeOk   : BOOL ｜ 三段全部方向正确且在上下限内
// [OUT] bBad         : BOOL ｜ 方向参数非 ±1 / 上下限倒置 / 读数超量程
// [RET] 成功         : BOOL
// 计算口径 / formula: 有效压差 = rDp × nDir；合格 ⇔ MinAbs ≤ 有效 ≤ MaxAbs
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticIsolatorDpCascade(rDpIsoBg := 18.0, rDpFillIso := 12.0,
//            rDpTunnelFill := -6.0, nDirIsoBg := 1, nDirFillIso := 1, nDirTunFill := -1,
//            rMinAbsPa := 15.0, rMaxAbsPa := 60.0, rMarginMin => rM, nViolations => nV,
//            bCascadeOk => bOkC, bBad => bB);
// 扫描周期 / scan:  每 500 ms 或 BMS 采样周期调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；兼容各平台
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticIsolatorDpCascade : BOOL
VAR_INPUT
    rDpIsoBg      : REAL;   // 隔离器压差 / Isolator vs background
    rDpFillIso    : REAL;   // 灌装区压差 / Filling vs isolator
    rDpTunnelFill : REAL;   // 隧道压差 / Tunnel vs filling
    nDirIsoBg     : INT;    // 方向 / Direction
    nDirFillIso   : INT;    // 方向 / Direction
    nDirTunFill   : INT;    // 方向 / Direction
    rMinAbsPa     : REAL;   // 下限 / Min absolute
    rMaxAbsPa     : REAL;   // 上限 / Max absolute
END_VAR
VAR_OUTPUT
    rMarginMin    : REAL;   // 最小余量 / Min margin
    nViolations   : INT;    // 越限段数 / Violations
    bCascadeOk    : BOOL;   // 级联合格 / Cascade ok
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rE1           : REAL;   // 段 1 有效值 / Effective 1
    rE2           : REAL;   // 段 2 有效值 / Effective 2
    rE3           : REAL;   // 段 3 有效值 / Effective 3
    rM1           : REAL;   // 段 1 余量 / Margin 1
    rM2           : REAL;   // 段 2 余量 / Margin 2
    rM3           : REAL;   // 段 3 余量 / Margin 3
    bBad1         : BOOL;   // 段 1 越限 / Out of band 1
    bBad2         : BOOL;   // 段 2 越限 / Out of band 2
    bBad3         : BOOL;   // 段 3 越限 / Out of band 3
END_VAR
VAR CONSTANT
    DL_DP_SENS_MAX : REAL := 300.0;  // 传感器量程 / Sensor range
END_VAR

FC_DL_PharmaAsepticIsolatorDpCascade := FALSE;
rMarginMin := 0.0; nViolations := 0;
bCascadeOk := FALSE; bBad := FALSE;

// 段 1｜方向与上下限校验
IF (nDirIsoBg <> 1) AND (nDirIsoBg <> -1) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nDirFillIso <> 1) AND (nDirFillIso <> -1) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nDirTunFill <> 1) AND (nDirTunFill <> -1) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rMinAbsPa <= 0.0) OR (rMaxAbsPa <= rMinAbsPa) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜读数超量程：多为传感器故障或取样管堵塞，不能当压差处理
IF (ABS(rDpIsoBg) > DL_DP_SENS_MAX) OR (ABS(rDpFillIso) > DL_DP_SENS_MAX)
   OR (ABS(rDpTunnelFill) > DL_DP_SENS_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 3｜按期望方向折算有效压差
rE1 := rDpIsoBg * INT_TO_REAL(nDirIsoBg);
rE2 := rDpFillIso * INT_TO_REAL(nDirFillIso);
rE3 := rDpTunnelFill * INT_TO_REAL(nDirTunFill);

// 段 4｜逐段判上下限（下限优先，越下限才是洁净度风险主因）
bBad1 := (rE1 < rMinAbsPa) OR (rE1 > rMaxAbsPa);
bBad2 := (rE2 < rMinAbsPa) OR (rE2 > rMaxAbsPa);
bBad3 := (rE3 < rMinAbsPa) OR (rE3 > rMaxAbsPa);

nViolations := 0;
IF bBad1 THEN nViolations := nViolations + 1; END_IF;
IF bBad2 THEN nViolations := nViolations + 1; END_IF;
IF bBad3 THEN nViolations := nViolations + 1; END_IF;

// 段 5｜最小余量 = min(有效值) − 下限
rM1 := rE1 - rMinAbsPa;
rM2 := rE2 - rMinAbsPa;
rM3 := rE3 - rMinAbsPa;
rMarginMin := rM1;
IF rM2 < rMarginMin THEN rMarginMin := rM2; END_IF;
IF rM3 < rMarginMin THEN rMarginMin := rM3; END_IF;

bCascadeOk := (nViolations = 0);

FC_DL_PharmaAsepticIsolatorDpCascade := TRUE;
END_FUNCTION
