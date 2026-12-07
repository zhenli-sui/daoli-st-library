(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBEnableDone
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_EnableDone ｜ License MIT
 *                         来源文件：tests/fixtures/positive/FB_EnableDone.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// X9 - the level-controlled trigger with the edge-triggered completion output.
// This is the shape 'tcpou.py new --type fb' scaffolded by default until the
// --shape flag was added, so every FB created with this skill inherited it.
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] bEnable            : BOOL ｜ X9 - Enable pairs with Valid, not Done
// [OUT  ] bDone              : BOOL ｜ 原文无注
// [OUT  ] bBusy              : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/SionVerhoef/twincat-st（参数语义以该文档为准）
// 调用示例 / usage:  FB_EnableDone(bEnable := TRUE);
//   输出 bDone、bBusy 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_EnableDone
VAR_INPUT
    bEnable : BOOL;                 // X9 - Enable pairs with Valid, not Done
END_VAR
VAR_OUTPUT
    bDone : BOOL;
    bBusy : BOOL;
END_VAR
bBusy := bEnable AND NOT bDone;

END_FUNCTION_BLOCK
