(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCINCDEC
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU INC_DEC ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/INC_DEC.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK INC_DEC
VAR_INPUT
    CHa : BOOL;
    CHb : BOOL;
    RST : BOOL;
END_VAR

VAR_OUTPUT
    dir : BOOL;
    cnt : INT;
END_VAR

VAR
    edgea : BOOL;
    clk : BOOL;
    clka : BOOL;
    clkb : BOOL;
    edgeb : BOOL;
    axb : BOOL;
END_VAR
axb := cha XOR chb;

(* create pulses for channel a *)
clka := cha XOR edgea;
edgea := cha;

clkb := chb XOR edgeb;
edgeb := chb;

(* create pulses for both channels *)
clk := clka OR clkb;

(* set the direction output *)
IF axb AND clka THEN dir := TRUE; END_IF;
IF axb AND clkb THEN dir := FALSE; END_IF;

(* increment or decrement the counter *)
IF clk AND dir THEN cnt := cnt + 1; END_IF;
IF clk AND NOT dir THEN cnt := cnt -1; END_IF;

(* reset the counter if rst active *)
IF rst THEN cnt := 0; END_IF;

END_FUNCTION_BLOCK
