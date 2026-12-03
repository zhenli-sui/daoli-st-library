(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscLtimeToUtc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.LTIME_TO_UTC ｜ 原 POU LTIME_TO_UTC ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] LOCAL_TIME         : DATE_AND_TIME ｜ 原文无注
// [IN   ] FC_DL_OscDst       : BOOL ｜ 原文无注
// [IN   ] TIME_ZONE_OFFSET   : INT ｜ 原文无注
// [RET  ] <return>           : DATE_AND_TIME
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_OscLtimeToUtc(LOCAL_TIME := stTmp, FC_DL_OscDst := TRUE, TIME_ZONE_OFFSET := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OscLtimeToUtc : DATE_AND_TIME (* Time and date *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=128 *)
	VAR_INPUT
		LOCAL_TIME : DATE_AND_TIME;
		FC_DL_OscDst : BOOL;
		TIME_ZONE_OFFSET : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=128*)
    FC_DL_OscLtimeToUtc := UDINT_TO_DT(DT_TO_UDINT(LOCAL_TIME) - INT_TO_UDINT(TIME_ZONE_OFFSET) * 60);
    IF FC_DL_OscDst THEN FC_DL_OscLtimeToUtc := FC_DL_OscLtimeToUtc - T#1h; END_IF

    (* revision history
    hm 5.7.2007		rev 1.0		
    	original version

    hm 5.11.2007		rev 1.1
    	replaced literal constant with variable because of error in möller ecp4 compiler

    hm	12.nov 2007	rev 1.2
    	changed Type of TIME_ZONE_OFFSET from time to int to allow for time zones with negative FC_DL_OscOffset

    hm	8. dec 2007	rev 1.3
    	corrected a problem with TIME_ZONE_OFFSET

    hm	14. oct. 2008	rev 1.4
    	changed TIME_ZONE_OFFSET from int to real to allow for half FC_DL_OscHour FC_DL_OscOffset

    hm	20. oct. 2006	rev 1.5
    	changed TIME_ZONE_OFFSET from Real to INT, now in Minutes

    hm	27. feb. 2009	rev 1.6
    	added type conversions to avoid warnings under codesys 3.0

    ks	13. nov. 2009	rev 1.7
    	corrected error in formula

    *)
END_FUNCTION
