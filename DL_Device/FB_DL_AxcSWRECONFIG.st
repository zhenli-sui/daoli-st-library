(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcSWRECONFIG
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU SW_RECONFIG ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_building/POUs/electrical/SW_RECONFIG.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK SW_RECONFIG
VAR_INPUT
	IN : BOOL;
	TD : TIME;
	TR : TIME;
END_VAR
VAR_OUTPUT
	Q : BOOL;
END_VAR
VAR
	T1, T2 : TON;
	INV: BOOL;
END_VAR


(*
version 1.0	22. oct. 2008
programmer 	hugo
tested by	oscat

SW_reconfig detects if an input is high or low active and debounces the input

*)
(* run debounce circuit *)
t1(in := IN, PT := TD);

IF tr > t#0s THEN
	(* generate output *)
	Q := t1.Q XOR inv;
	(* reconfiguration timer *)
	T2(in := Q, pt := TR);
	(* when T2.Q goes high then reverse INV *)
	IF T2.Q THEN INV := NOT INV; END_IF;
ELSE
	Q := t1.Q;
END_IF;



(* revision history
hm	22.10.2008	rev 1.0
	original version

*)

END_FUNCTION_BLOCK
