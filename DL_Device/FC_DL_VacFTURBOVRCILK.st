(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VacFTURBOVRCILK
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/pcdshub/lcls-twincat-vacuum ｜ 原 POU F_TURBO_VRC_ILK ｜ License BSD-3-CLAUSE
 *                         来源文件：L2SIVacuum/POUs/Functions/Valves/functions/F_TURBO_VRC_ILK.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Vac
 * 免责 (Notice)         : 版权归上游作者，按 BSD-3-CLAUSE 条款使用
 *============================================================================*)
(* Close the vic if the roughing pump pirani loses its at-vac setpoint while the turbo is pumping *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] i_xHiVac           : BOOL ｜ 原文无注
// [IN   ] i_xRunPTM          : BOOL ｜ 原文无注
// [IN   ] i_xFLVac           : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/pcdshub/lcls-twincat-vacuum（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := F_TURBO_VRC_ILK(i_xHiVac := TRUE, i_xRunPTM := TRUE, i_xFLVac := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_TURBO_VRC_ILK : BOOL
VAR_INPUT

    i_xHiVac 	: BOOL;
    i_xRunPTM	: BOOL;
    i_xFLVac	: BOOL;

END_VAR
VAR

    rHysterisis : REAL := 0;

    xInterlock: BOOL;
    rTolerance: REAL := 20;
END_VAR
(* Close the vic if the roughing pump pirani loses its at-vac setpoint while the turbo is pumping *)
F_TURBO_VRC_ILK := (NOT i_xHiVac AND NOT i_xRunPTM AND NOT i_xFLVac) OR
                    (NOT i_xRunPTM AND i_xFLVac) OR
                    (i_xRunPTM AND i_xFLVac);

END_FUNCTION
