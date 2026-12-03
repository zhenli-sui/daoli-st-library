(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicWasherQuality
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicWasherQuality ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/tunnel_washer_chain/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic quality decision of a tunnel washer, one function block called once per 100 ms scan.
   When a batch is done, on the rising edge of BatchDone, it decides once what happens to the batch,
   in this order: a clean batch, soil at most 70 % and rinse water at most 1.5 mS/cm, is released
   (1); heavy soil with weak detergent, below 3 mS/cm, is washed again with a detergent dose (2); a
   dirty rinse gets an extended rinse (3); what is left, heavy soil although the detergent is
   strong, is held for an operator if one is available (4), and rejected if not (5). The decision
   holds until the next batch, and each batch counts once. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] BatchDone          : BOOL ｜ 原文无注
// [IN   ] SoilLevel          : REAL ｜ 原文无注
// [IN   ] Conductivity       : REAL ｜ 原文无注
// [IN   ] RinseConductivity  : REAL ｜ 原文无注
// [IN   ] OperatorAvailable  : BOOL ｜ 原文无注
// [OUT  ] Decision           : INT ｜ 原文无注
// [OUT  ] Released           : UDINT ｜ 原文无注
// [OUT  ] Dosed              : UDINT ｜ 原文无注
// [OUT  ] Rinsed             : UDINT ｜ 原文无注
// [OUT  ] Held               : UDINT ｜ 原文无注
// [OUT  ] Rejected           : UDINT ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicWasherQuality(BatchDone := TRUE, SoilLevel := 1.0, Conductivity := 1.0, RinseConductivity := 1.0, OperatorAvailable := TRUE);
//   输出 Decision、Released、Dosed、Rinsed、Held、Rejected 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicWasherQuality
VAR_INPUT
    BatchDone : BOOL;
    SoilLevel : REAL;
    Conductivity : REAL;
    RinseConductivity : REAL;
    OperatorAvailable : BOOL;
END_VAR
VAR_OUTPUT
    Decision : INT;
    Released : UDINT;
    Dosed : UDINT;
    Rinsed : UDINT;
    Held : UDINT;
    Rejected : UDINT;
END_VAR
VAR
    BatchEdge : R_TRIG;
END_VAR

BatchEdge(CLK := BatchDone);
IF BatchEdge.Q THEN
    IF SoilLevel <= REAL#70.0 AND RinseConductivity <= REAL#1.5 THEN
        Decision := INT#1;
        Released := Released + UDINT#1;
    ELSIF SoilLevel > REAL#70.0 AND Conductivity < REAL#3.0 THEN
        Decision := INT#2;
        Dosed := Dosed + UDINT#1;
    ELSIF RinseConductivity > REAL#1.5 THEN
        Decision := INT#3;
        Rinsed := Rinsed + UDINT#1;
    ELSIF OperatorAvailable THEN
        Decision := INT#4;
        Held := Held + UDINT#1;
    ELSE
        Decision := INT#5;
        Rejected := Rejected + UDINT#1;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
