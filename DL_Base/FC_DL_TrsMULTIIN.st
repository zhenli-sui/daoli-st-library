(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsMULTIIN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU MULTI_IN ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/20_sensors/oscat_sensors.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* OSCAT BASIC 3.33 sensor helpers. *)

FUNCTION MULTI_IN : REAL
VAR_INPUT
    in_1 : REAL;
    in_2 : REAL;
    in_3 : REAL;
    default : REAL;
    in_min : REAL;
    in_max : REAL;
    mode : BYTE;
END_VAR
VAR
    count : INT;
    F1 : BOOL;
    F2 : BOOL;
    F3 : BOOL;
END_VAR
F1 := in_1 > in_min AND in_1 < in_max;
F2 := in_2 > in_min AND in_2 < in_max;
F3 := in_3 > in_min AND in_3 < in_max;

CASE mode OF
BYTE#0:
    count := 0;
    IF F1 THEN
        count := count + 1;
        MULTI_IN := in_1;
    ELSE
        MULTI_IN := 0.0;
    END_IF;
    IF F2 THEN
        count := count + 1;
        MULTI_IN := MULTI_IN + in_2;
    END_IF;
    IF F3 THEN
        count := count + 1;
        MULTI_IN := MULTI_IN + in_3;
    END_IF;
    IF count = 0 THEN
        MULTI_IN := default;
    ELSE
        MULTI_IN := MULTI_IN / DINT_TO_REAL(INT_TO_DINT(count));
    END_IF;
BYTE#1:
    MULTI_IN := SEL(G := F1, IN0 := default, IN1 := in_1);
BYTE#2:
    MULTI_IN := SEL(G := F2, IN0 := default, IN1 := in_2);
BYTE#3:
    MULTI_IN := SEL(G := F3, IN0 := default, IN1 := in_3);
BYTE#4:
    MULTI_IN := default;
BYTE#5:
    MULTI_IN := SEL(G := F1, IN0 := in_max, IN1 := in_1);
    IF F2 AND in_2 < MULTI_IN THEN
        MULTI_IN := in_2;
    END_IF;
    IF F3 AND in_3 < MULTI_IN THEN
        MULTI_IN := in_3;
    END_IF;
    IF MULTI_IN = in_max THEN
        MULTI_IN := default;
    END_IF;
BYTE#6:
    MULTI_IN := SEL(G := F1, IN0 := in_min, IN1 := in_1);
    IF F2 AND in_2 > MULTI_IN THEN
        MULTI_IN := in_2;
    END_IF;
    IF F3 AND in_3 > MULTI_IN THEN
        MULTI_IN := in_3;
    END_IF;
    IF MULTI_IN = in_min THEN
        MULTI_IN := default;
    END_IF;
BYTE#7:
    IF F1 AND F2 AND F3 THEN
        MULTI_IN := MID3(IN1 := in_1, IN2 := in_2, IN3 := in_3);
    ELSIF F1 AND F2 THEN
        MULTI_IN := MIN(IN1 := in_1, IN2 := in_2);
    ELSIF F1 AND F3 THEN
        MULTI_IN := MIN(IN1 := in_1, IN2 := in_3);
    ELSIF F2 AND F3 THEN
        MULTI_IN := MIN(IN1 := in_2, IN2 := in_3);
    ELSIF F1 THEN
        MULTI_IN := in_1;
    ELSIF F2 THEN
        MULTI_IN := in_2;
    ELSIF F3 THEN
        MULTI_IN := in_3;
    ELSE
        MULTI_IN := default;
    END_IF;
ELSE
    MULTI_IN := 0.0;
END_CASE;

END_FUNCTION
