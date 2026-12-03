(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscFindp
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.FINDP ｜ 原 POU FINDP ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] STR                : STRING[STRING_LENGTH] ｜ 原文无注
// [IN   ] SRC                : STRING[STRING_LENGTH] ｜ 原文无注
// [IN   ] POS                : INT ｜ 原文无注
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_OscFindp(STR := 'text', SRC := 'text', POS := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OscFindp : INT (* String *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=159 *)
	VAR_INPUT
		STR : STRING[STRING_LENGTH];
		SRC : STRING[STRING_LENGTH];
		POS : INT;
	END_VAR
	VAR
		i : INT;
		ls : INT;
		lx : INT;
		stp : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=159*)
    ls := LEN(STR);
    lx := LEN(SRC);
    IF ls < lx OR lx = 0 THEN RETURN; END_IF
    stp := ls - lx + 1;
    FOR i := MAX(POS,1) TO stp DO
    	IF MID(STR,lx,i) = SRC THEN
    		FC_DL_OscFindp := i;
    		RETURN;
    	END_IF
    END_FOR
    FC_DL_OscFindp := 0;

    (* revision histroy
    hm	4. feb. 2008	rev 1.0
    	original release

    hm	29. feb 2008	rev 1.1
    	ADDED MAX(POS,1) in loop initialization

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(STRING_LENGTH)
    *)	

END_FUNCTION
