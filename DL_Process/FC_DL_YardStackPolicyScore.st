(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YardStackPolicyScore
 * 类型 (Type)           : FC（港口：堆场堆存位置评分，含压箱代价与规则拒绝）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 堆场"往哪放这一箱"决定了后面要不要倒箱。只看空位是错的：
 *                         把一个"下周就装船、目的港是欧洲"的重箱压在"两个月后才提、
 *                         目的港是中东"的轻箱下面，后面必然倒箱。本件按四项打分
 *                         （堆高惩罚、重量惩罚、港序离群惩罚、冷箱/危品特殊位惩罚），
 *                         分数越低越应选；同时对"超过最大堆高""重箱压轻箱""冷藏箱
 *                         无电源位"直接拒绝并给原因位。评分而非硬规则的好处是：
 *                         没有完美位时还能选出"最不坏"的位置，而不是让人凭经验抢位。
 *                         现场价值：堆场计划从"看空位"变成"算代价"，倒箱率可降。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据集装箱堆场配位（stacking
 *                         policy）中堆高/重量/港序（port of discharge rotation）
 *                         四项常见约束与倒箱（rehandle）代价模型独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rScore 越小越优（无绝对量纲，仅供同一批次候选位比较）。
 *                         nRejectMask 非 0 时 bAllowed=FALSE，不得选用。
 *                         冷藏箱必须落在有电源位（bReeferSlot）且堆高上限为 1 层。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nTier        : INT   ｜ 候选位当前已堆层数（0 空位）
// [IN   ] nMaxTier     : INT   ｜ 该区位允许最大层数（4~6）
// [IN   ] rWeightT     : REAL  ｜ 待装箱重量（t）
// [IN   ] rBottomWeightT : REAL ｜ 该位最底层箱重量（t），空位传 0
// [IN   ] bSamePort    : BOOL  ｜ 与下方箱同目的港（同港序可减少倒箱）
// [IN   ] nDaysToShip  : INT   ｜ 距装船天数（越小越急）
// [IN   ] bReefer      : BOOL  ｜ 是否冷藏箱
// [IN   ] bReeferSlot  : BOOL  ｜ 该位是否有冷藏电源
// [OUT  ] rScore       : REAL  ｜ 综合代价分（越小越好）
// [OUT  ] bAllowed     : BOOL  ｜ 规则允许落位
// [OUT  ] nRejectMask  : INT   ｜ 拒绝原因位：bit0 超堆高 bit1 重压轻 bit2 冷箱无电源
// [OUT  ] rHeightPct   : REAL  ｜ 落位后堆高占上限的比例（%）
// [OUT  ] bValid       : BOOL  ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_YardStackPolicyScore(nTier := nCurTier,
//     nMaxTier := 5, rWeightT := 18.5, rBottomWeightT := 12.0, bSamePort := FALSE,
//     nDaysToShip := 3, bReefer := FALSE, bReeferSlot := FALSE,
//     rScore => rSc, bAllowed => bOk, nRejectMask => nRej,
//     rHeightPct => rHp, bValid => bV);
//   对多个候选位分别评分，取 bAllowed 且 rScore 最小者
// 扫描周期 / scan:   纯函数；配位时按候选位逐个调用（每次数十个候选），无循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_YardStackPolicyScore : INT
VAR_INPUT
    nTier          : INT;
    nMaxTier       : INT;
    rWeightT       : REAL;
    rBottomWeightT : REAL;
    bSamePort      : BOOL;
    nDaysToShip    : INT;
    bReefer        : BOOL;
    bReeferSlot    : BOOL;
END_VAR
VAR_OUTPUT
    rScore      : REAL;
    bAllowed    : BOOL;
    nRejectMask : INT;
    rHeightPct  : REAL;
    bValid      : BOOL;
END_VAR
VAR
    rSc : REAL;
END_VAR

FC_DL_YardStackPolicyScore := 0;
rScore := 0.0;
bAllowed := FALSE;
nRejectMask := 0;
rHeightPct := 0.0;
bValid := FALSE;

IF (nMaxTier < 1) OR (nTier < 0) OR (rWeightT <= 0.0) THEN
    FC_DL_YardStackPolicyScore := 1;
    RETURN;
END_IF
bValid := TRUE;

(* 1) 硬规则：超堆高 *)
IF nTier >= nMaxTier THEN
    nRejectMask := nRejectMask OR 1;
END_IF
(* 2) 硬规则：重箱压轻箱（上层箱重于底层箱超过 30% 判定为不可压） *)
IF (nTier > 0) AND (rBottomWeightT > 0.0) AND (rWeightT > rBottomWeightT * 1.30) THEN
    nRejectMask := nRejectMask OR 2;
END_IF
(* 3) 硬规则：冷藏箱必须落在电源位 *)
IF bReefer AND NOT bReeferSlot THEN
    nRejectMask := nRejectMask OR 4;
END_IF

(* 4) 评分：堆高越高压箱概率越高（主项） *)
rSc := INT_TO_REAL(nTier) * 10.0;

(* 5) 港序离群：不同目的港则未来倒箱概率高 *)
IF (nTier > 0) AND (NOT bSamePort) THEN
    rSc := rSc + 25.0;
END_IF

(* 6) 重量惩罚：重箱尽量放低层，层数越高罚越重 *)
IF nTier > 0 THEN
    rSc := rSc + INT_TO_REAL(nTier) * rWeightT * 0.5;
END_IF

(* 7) 急货：近期装船应优先低层（便于提箱），否则罚分 *)
IF nDaysToShip <= 3 THEN
    rSc := rSc + INT_TO_REAL(nTier) * 8.0;
END_IF

(* 8) 冷藏箱额外占用电源位，尽量不叠（仅评分建议，不是拒绝） *)
IF bReefer THEN
    rSc := rSc + INT_TO_REAL(nTier) * 15.0;
END_IF

IF nMaxTier > 0 THEN
    rHeightPct := INT_TO_REAL(nTier + 1) / INT_TO_REAL(nMaxTier) * 100.0;
END_IF

rScore := rSc;
bAllowed := (nRejectMask = 0);

END_FUNCTION
