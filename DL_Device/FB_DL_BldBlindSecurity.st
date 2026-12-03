(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldBlindSecurity
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.BLIND_SECURITY ｜ 原 POU BLIND_SECURITY ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] UP                 : BOOL ｜ 原文无注
// [IN   ] DN                 : BOOL ｜ 原文无注
// [IN   ] S_IN               : BYTE ｜ 原文无注
// [IN   ] PI                 : BYTE ｜ 原文无注
// [IN   ] AI                 : BYTE ｜ 原文无注
// [IN   ] FIRE               : BOOL ｜ 原文无注
// [IN   ] WIND               : BOOL ｜ 原文无注
// [IN   ] ALARM              : BOOL ｜ 原文无注
// [IN   ] DOOR               : BOOL ｜ 原文无注
// [IN   ] RAIN               : BOOL ｜ 原文无注
// [IN   ] ALARM_UP           : BOOL := TRUE ｜ 原文无注
// [IN   ] WIND_UP            : BOOL := TRUE ｜ 原文无注
// [IN   ] RAIN_UP            : BOOL := FALSE ｜ 原文无注
// [OUT  ] QU                 : BOOL ｜ 原文无注
// [OUT  ] QD                 : BOOL ｜ 原文无注
// [OUT  ] STATUS             : BYTE ｜ 原文无注
// [OUT  ] PO                 : BYTE ｜ 原文无注
// [OUT  ] AO                 : BYTE ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_BldBlindSecurity(UP := TRUE, DN := TRUE, S_IN := 16#01, PI := 16#01, AI := 16#01, FIRE := TRUE);
//   输出 QU、QD、STATUS、PO、AO 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BldBlindSecurity (* Jalousie *)(* http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=89 *)
    VAR_INPUT 
        UP : BOOL;
        DN : BOOL;
        S_IN : BYTE;
        PI : BYTE;
        AI : BYTE;
        FIRE : BOOL;
        WIND : BOOL;
        ALARM : BOOL;
        DOOR : BOOL;
        RAIN : BOOL;
        ALARM_UP : BOOL := TRUE;
        WIND_UP : BOOL := TRUE;
        RAIN_UP : BOOL := FALSE;
    END_VAR
    VAR_OUTPUT 
        QU : BOOL;
        QD : BOOL;
        STATUS : BYTE;
        PO : BYTE;
        AO : BYTE;
    END_VAR
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=89*)
    IF FIRE THEN
    	QU := TRUE;
    	QD := FALSE;
    	STATUS := 111;
    ELSIF WIND THEN
    	QU := WIND_UP;
    	QD := NOT WIND_UP;
    	STATUS := 112;
    ELSIF ALARM THEN
    	QU := ALARM_UP;
    	QD := NOT ALARM_UP;
    	STATUS := 113;
    ELSIF DOOR THEN
    	QU := TRUE;
    	QD := FALSE;
    	STATUS := 114;
    ELSIF RAIN AND NOT (UP XOR DN) THEN
    	QU := RAIN_UP;
    	QD := NOT RAIN_UP;
    	STATUS := 115;
    ELSE
    	QU := UP;
    	QD := DN;
    	STATUS := S_IN;
    	PO := PI;
    	AO := AI;
    END_IF


    (* revision history
    hm	29. sep 2007	rev 1.0
    	original release

    hm	6. oct 2007		rev 1.1
    	added pos and angle inputs and outputs
    	manual will override RAIN position
    	ALARM position can now be configured

    hm		12. feb. 2008	rev 1.2
    	added config variables RAIN_UP and WIND_UP
    	position for RAIN and WIND is now configurable
    *)


END_FUNCTION_BLOCK
