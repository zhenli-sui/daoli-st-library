(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicFillingController
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicFillingController ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/pharma_filling_builder_state/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic vial filler, one function block called once per 50 ms scan. The recipe is valid with
   a volume above 0 up to 100 ml, a pump speed above 0 up to 100 % and a weight window whose high
   limit is above its low one. A new vial, the rising edge of VialPresent, starts with StartCommand:
   prime (10) for one scan, fill (20) with the pump running until FillDone, then check the weight
   (30) once the scale has settled for 300 ms. Inside the window the vial is complete (100); outside
   it is rejected (40) and the reject gate opens. Either way the filler waits until the vial has
   left before it takes the next one, so that no vial is filled twice. A fill that has not finished
   after 5 s stops the pump in a fault (90) until a reset. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] StartCommand       : BOOL ｜ 原文无注
// [IN   ] VialPresent        : BOOL ｜ 原文无注
// [IN   ] FillDone           : BOOL ｜ 原文无注
// [IN   ] WeightG            : REAL ｜ 原文无注
// [IN   ] ResetCommand       : BOOL ｜ 原文无注
// [IN   ] VolumeMl           : REAL ｜ 原文无注
// [IN   ] PumpSpeedPct       : REAL ｜ 原文无注
// [IN   ] LowWeightG         : REAL ｜ 原文无注
// [IN   ] HighWeightG        : REAL ｜ 原文无注
// [OUT  ] StateId            : INT ｜ 原文无注
// [OUT  ] PumpRun            : BOOL ｜ 原文无注
// [OUT  ] RejectGate         : BOOL ｜ 原文无注
// [OUT  ] Faulted            : BOOL ｜ 原文无注
// [OUT  ] RecipeValid        : BOOL ｜ 原文无注
// [OUT  ] Completed          : UDINT ｜ 原文无注
// [OUT  ] Rejected           : UDINT ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicFillingController(StartCommand := TRUE, VialPresent := TRUE, FillDone := TRUE, WeightG := 1.0, ResetCommand := TRUE, VolumeMl := 1.0);
//   输出 StateId、PumpRun、RejectGate、Faulted、RecipeValid、Completed、Rejected 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicFillingController
VAR_INPUT
    StartCommand : BOOL;
    VialPresent : BOOL;
    FillDone : BOOL;
    WeightG : REAL;
    ResetCommand : BOOL;
    VolumeMl : REAL;
    PumpSpeedPct : REAL;
    LowWeightG : REAL;
    HighWeightG : REAL;
END_VAR
VAR_OUTPUT
    StateId : INT;
    PumpRun : BOOL;
    RejectGate : BOOL;
    Faulted : BOOL;
    RecipeValid : BOOL;
    Completed : UDINT;
    Rejected : UDINT;
END_VAR
VAR
    VialEdge : R_TRIG;
    NewVial : BOOL;
    InState : TON;
    NextId : INT;
END_VAR

RecipeValid := VolumeMl > REAL#0.0 AND VolumeMl <= REAL#100.0 AND PumpSpeedPct > REAL#0.0 AND PumpSpeedPct <= REAL#100.0
               AND HighWeightG > LowWeightG;
VialEdge(CLK := VialPresent);
IF VialEdge.Q THEN
    NewVial := TRUE;
END_IF;
IF NOT VialPresent THEN
    NewVial := FALSE;
END_IF;
InState(IN := TRUE, PT := T#1h);
NextId := StateId;
CASE StateId OF
    0:
        IF StartCommand AND NewVial AND RecipeValid THEN
            NextId := INT#10;
            NewVial := FALSE;
        END_IF;
    10:
        NextId := INT#20;
    20:
        IF FillDone THEN
            NextId := INT#30;
        ELSIF InState.ET >= T#5s THEN
            NextId := INT#90;
        END_IF;
    30:
        IF InState.ET >= T#300ms THEN
            IF WeightG >= LowWeightG AND WeightG <= HighWeightG THEN
                NextId := INT#100;
                Completed := Completed + UDINT#1;
            ELSE
                NextId := INT#40;
                Rejected := Rejected + UDINT#1;
            END_IF;
        END_IF;
    40, 100:
        IF NOT VialPresent THEN
            NextId := INT#0;
        END_IF;
    90:
        IF ResetCommand THEN
            NextId := INT#0;
        END_IF;
END_CASE;
IF NextId <> StateId THEN
    StateId := NextId;
    (* The new state counts its time from 0 in the next scan. *)
    InState(IN := FALSE);
END_IF;
PumpRun := StateId = INT#20;
RejectGate := StateId = INT#40;
Faulted := StateId = INT#90;

END_FUNCTION_BLOCK
