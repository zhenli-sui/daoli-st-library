(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NetMd5Aux
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU MD5_AUX ｜ License MIT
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
// [IN   ] N                  : INT ｜ 原文无注
// [IN   ] A                  : DWORD ｜ 原文无注
// [IN   ] B                  : DWORD ｜ 原文无注
// [IN   ] C                  : DWORD ｜ 原文无注
// [IN   ] D                  : DWORD ｜ 原文无注
// [IN   ] X                  : DWORD ｜ 原文无注
// [IN   ] U                  : INT ｜ 原文无注
// [IN   ] T                  : DWORD ｜ 原文无注
// [RET  ] <return>           : DWORD
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_NetMd5Aux(N := 1, A := 16#01, B := 16#01, C := 16#01, D := 16#01, X := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_NetMd5Aux : DWORD (* Convert *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=79 *)
    VAR_INPUT 
        N : INT;
        A : DWORD;
        B : DWORD;
        C : DWORD;
        D : DWORD;
        X : DWORD;
        U : INT;
        T : DWORD;
    END_VAR
    VAR 
        w : DWORD;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=79*)
    CASE N OF
    	1: w := (B AND C) OR (NOT(B) AND D);
    	2: w := (B AND D) OR (C AND NOT D);
    	3: w := (B XOR C XOR D);
    	4: w := (C XOR (B OR  NOT(D)));
    END_CASE

    FC_DL_NetMd5Aux := B + ROL(A + w + X + T,U);

    (* revision history

    ks	6. dec. 2009 rev 1.0
    	original version

    *)
END_FUNCTION
