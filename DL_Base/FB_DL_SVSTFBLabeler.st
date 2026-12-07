(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBLabeler
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_Labeler ｜ License MIT
 *                         来源文件：evals/fixture-line/POUs/FB_Labeler.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nLabels            : UDINT ｜ 原文无注
// [IN   ] pRoll              : POINTER TO UDINT ｜ remaining labels on the roll, from the HMI
// [IN   ] bSecondLabel       : BOOL ｜ this product carries a second (back) label
// [OUT  ] nRollsUsed         : UDINT ｜ 原文无注
// [OUT  ] bRollLow           : BOOL ｜ 原文无注
// [OUT  ] fLabelOffset       : LREAL ｜ mm from the first label to the second; 0 when there is none
// 依据 / source: 上游文档 https://github.com/SionVerhoef/twincat-st（参数语义以该文档为准）
// 调用示例 / usage:  FB_Labeler(nLabels := 1, pRoll := aRef, bSecondLabel := TRUE);
//   输出 nRollsUsed、bRollLow、fLabelOffset 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_Labeler
VAR_INPUT
    nLabels      : UDINT;
    pRoll        : POINTER TO UDINT;    // remaining labels on the roll, from the HMI
    bSecondLabel : BOOL;                // this product carries a second (back) label
END_VAR
VAR_OUTPUT
    nRollsUsed   : UDINT;
    bRollLow     : BOOL;
    fLabelOffset : LREAL;               // mm from the first label to the second; 0 when there is none
END_VAR
VAR CONSTANT
    cLabelsPerRoll     : UDINT := 2000;
    cSecondLabelOffset : LREAL := 12.5; // mm, set by the applicator spacing
END_VAR
nRollsUsed := nLabels / cLabelsPerRoll;
IF pRoll <> 0 THEN
    bRollLow := pRoll^ < 100;
END_IF
IF bSecondLabel THEN
    fLabelOffset := cSecondLabelOffset;
ELSE
    fLabelOffset := 0.0;
END_IF
END_FUNCTION_BLOCK
