(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsFIFO16
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU FIFO_16 ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/14_memory_modules/oscat_memory_modules.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* OSCAT BASIC 3.33 memory modules. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] DIN                : DWORD ｜ 原文无注
// [IN   ] E                  : BOOL := TRUE ｜ 原文无注
// [IN   ] RD                 : BOOL ｜ 原文无注
// [IN   ] WD                 : BOOL ｜ 原文无注
// [IN   ] RST                : BOOL ｜ 原文无注
// [OUT  ] DOUT               : DWORD ｜ 原文无注
// [OUT  ] EMPTY              : BOOL := TRUE ｜ 原文无注
// [OUT  ] FULL               : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FIFO_16(DIN := 16#01, E := TRUE, RD := TRUE, WD := TRUE, RST := TRUE);
//   输出 DOUT、EMPTY、FULL 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK FIFO_16
VAR_INPUT
    DIN : DWORD;
    E : BOOL := TRUE;
    RD : BOOL;
    WD : BOOL;
    RST : BOOL;
END_VAR
VAR_OUTPUT
    DOUT : DWORD;
    EMPTY : BOOL := TRUE;
    FULL : BOOL;
END_VAR
VAR
    Fifo : ARRAY[0..15] OF DWORD;
    Pr : INT;
    Pw : INT;
END_VAR

IF RST THEN
    Pw := Pr;
    FULL := FALSE;
    EMPTY := TRUE;
    DOUT := DWORD#0;
ELSIF E THEN
    IF NOT EMPTY AND RD THEN
        DOUT := Fifo[Pr];
        IF Pr >= INT#15 THEN
            Pr := INT#0;
        ELSE
            Pr := Pr + INT#1;
        END_IF;
        EMPTY := Pr = Pw;
        FULL := FALSE;
    END_IF;
    IF NOT FULL AND WD THEN
        Fifo[Pw] := DIN;
        IF Pw >= INT#15 THEN
            Pw := INT#0;
        ELSE
            Pw := Pw + INT#1;
        END_IF;
        FULL := Pw = Pr;
        EMPTY := FALSE;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
