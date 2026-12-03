(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetMoonPhase
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU MOON_PHASE ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] XDT                : DT ｜ 原文无注
// [IN   ] FC_DL_OscScale     : BYTE := 12 ｜ 原文无注
// [IN   ] UPDATE             : TIME := TIME#60m0s0ms ｜ 原文无注
// [OUT  ] PHASE              : BYTE ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_NetMoonPhase(XDT := stTmp, FC_DL_OscScale := 16#01, UPDATE := T#100ms);
//   输出 PHASE 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_NetMoonPhase (* Weather *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=206 *)
    VAR_INPUT 
        XDT : DT;
        FC_DL_OscScale : BYTE := 12;
        UPDATE : TIME := TIME#60m0s0ms;
    END_VAR
    VAR_OUTPUT 
        PHASE : BYTE;
    END_VAR
    VAR 
        x : UDINT;
        last_dt : DT;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=206*)
    IF XDT - last_dt > UPDATE THEN
    	x := (DT_TO_UDINT(XDT) - 603240) MOD 2551392;
    	PHASE := UDINT_TO_BYTE(FC_DL_OscScale * x / 2551392) ;
    	last_dt := XDT;
    END_IF

    (* revision history
    ks	15.may. 2011	rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
