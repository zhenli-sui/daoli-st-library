(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Osc2REALTODINT2
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ 原 POU _REAL_TO_DINT ｜ License OSCAT-Custom
 *                         来源文件：BASIC/_REAL_TO_DINT.st
 * 装配说明 (Assembly)   : 依赖件（为 R172 隔离件闭包而导入）；声明+实现体合一
 * 适配范围 (Scope)      : 仅命名规范化、去 @PROPERTIES/@KEY@ 标记；算法体保持上游原样
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDEP ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
(*  *)
FUNCTION FC_DL_Osc2REALTODINT2:DINT

(*Group:Default*)

VAR_INPUT
	X :	REAL;
END_VAR

IF REAL_TO_DINT(0.5) = DINT#1 THEN
  FC_DL_Osc2REALTODINT2 := REAL_TO_DINT(x);
  RETURN;
END_IF;

IF X > 0.0 THEN
  FC_DL_Osc2REALTODINT2 := REAL_TO_DINT(x+0.5); 
ELSIF X < 0.0 THEN 
  FC_DL_Osc2REALTODINT2 := REAL_TO_DINT(x-0.5); 
ELSE 
  FC_DL_Osc2REALTODINT2 := DINT#0;
END_IF;

END_FUNCTION
