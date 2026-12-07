(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineToolWearVbRateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         刀具后刀面磨损速率与剩余切削长度。磨损带 VB 随切削长度近似线性增长（正常磨损期），
 *                         因此「已磨多少 ÷ 已切多长」就是速率，用它外推剩余寿命比按时间盲换刀准确得多——
 *                         同一把刀切不同材料、不同参数时，时间口径完全失真，长度口径仍成立。
 *                         本件同时给磨损占用率（VB/寿命上限），并区分「磨损已超寿命」与「剩余长度不足安全余量」
 *                         两种处置：前者必须立即换刀，后者应在本次工序结束后换，不必中断当前件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机械加工工艺手册》刀具磨损章（正常磨损期 VB-长度线性段、磨钝标准 VB=0.3~0.6 mm）、
 *                         ISO 3685 刀具寿命试验；长度口径外推与两级处置为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 磨损 µm，长度 m，速率 µm/m。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVbStartUm : REAL ｜ 起始（或上次）后刀面磨损 µm
// [IN   ] rVbNowUm   : REAL ｜ 当前磨损 µm
// [IN   ] rCutLenM   : REAL ｜ 两次测量间累计切削长度 m
// [IN   ] rLifeUm    : REAL ｜ 磨钝标准（寿命上限）µm
// [IN   ] rMarginM   : REAL ｜ 要求的安全余量长度 m
// [OUT  ] rRateUmPerM: REAL ｜ 磨损速率 µm/m
// [OUT  ] rRemainM   : REAL ｜ 剩余可用切削长度 m
// [OUT  ] rUsedPct   : REAL ｜ 磨损占用率 %
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 余量不足 2 已超寿命或速率异常
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   速率 = (VB_now − VB_start) / 切削长度  [µm/m]
//   剩余长度 = (寿命 − VB_now) / 速率  [m]
//   占用率 = VB_now / 寿命 × 100  [%]
//   速率 ≤ 0 视为「未进入正常磨损」：剩余给饱和值 1.0E6 m、占用率照算、0 级
// 调用示例 / usage:
//   rR := FC_DL_MachineToolWearVbRateCalc(rVbStartUm := 80.0, rVbNowUm := 210.0,
//           rCutLenM := 45.0, rLifeUm := 400.0, rMarginM := 20.0,
//           rRateUmPerM => rRt, rRemainM => rRm, rUsedPct => rUp,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每次换刀/对刀或每班首件测量后）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineToolWearVbRateCalc : REAL
VAR_INPUT
    rVbStartUm : REAL;   // 起始磨损 [um] / Start flank wear
    rVbNowUm   : REAL;   // 当前磨损 [um] / Current flank wear
    rCutLenM   : REAL;   // 间隔切削长度 [m] / Cutting length between
    rLifeUm    : REAL;   // 磨钝标准 [um] / Tool life criterion
    rMarginM   : REAL;   // 安全余量 [m] / Safety margin length
END_VAR
VAR_OUTPUT
    rRateUmPerM : REAL;  // 磨损速率 [um/m] / Wear rate
    rRemainM    : REAL;  // 剩余长度 [m] / Remaining length
    rUsedPct    : REAL;  // 占用率 [%] / Used percent
    nLevel      : INT;   // 等级 / Level
    bBad        : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_SAT   : REAL := 1.0E6;    // 剩余饱和值 [m] / Remaining saturation
    DL_HUND  : REAL := 100.0;    // 百分比 [-] / Percent
END_VAR

// 段 1｜预置
FC_DL_MachineToolWearVbRateCalc := 0.0;
rRateUmPerM := 0.0;
rRemainM := DL_SAT;
rUsedPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rVbStartUm > -DL_BIG AND rVbStartUm < DL_BIG)
   OR NOT (rVbNowUm > -DL_BIG AND rVbNowUm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rCutLenM > -DL_BIG AND rCutLenM < DL_BIG)
   OR NOT (rLifeUm > -DL_BIG AND rLifeUm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rMarginM > -DL_BIG AND rMarginM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rCutLenM <= 0.0) OR (rLifeUm <= 0.0) OR (rMarginM < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rVbNowUm < rVbStartUm THEN
    bBad := TRUE;    // 磨损回落只能是测量错或换了刀，不能当速率用
    RETURN;
END_IF;

// 段 4｜占用率（先算，超寿命的件也要能看占用率）
rUsedPct := rVbNowUm / rLifeUm * DL_HUND;

// 段 5｜速率与剩余（零速率视为尚未进入正常磨损，给饱和值）
rRateUmPerM := (rVbNowUm - rVbStartUm) / rCutLenM;
IF rRateUmPerM > 0.0 THEN
    IF rVbNowUm >= rLifeUm THEN
        rRemainM := 0.0;
    ELSE
        rRemainM := (rLifeUm - rVbNowUm) / rRateUmPerM;
    END_IF;
ELSE
    rRemainM := DL_SAT;
END_IF;

// 段 6｜两级处置
IF rVbNowUm >= rLifeUm THEN
    nLevel := 2;    // 已到磨钝标准：立即换刀
ELSIF rRemainM < rMarginM THEN
    nLevel := 1;    // 余量不足：本工序后换，不中断当前件
END_IF;

FC_DL_MachineToolWearVbRateCalc := rRateUmPerM;
END_FUNCTION
