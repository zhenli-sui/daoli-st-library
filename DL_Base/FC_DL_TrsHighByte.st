(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsHighByte
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU HighByte ｜ License Apache-2.0
 *                         来源文件：crates/trust-runtime/tests/fixtures/bounded-c/overlays/src/main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* Bounded-C corpus, overlays: STRUCT OVERLAP members that share their bits (specification 02
   section 3.6; slice C1-15). Every scan writes the shared bits through one member and reads them
   through another: a double integer and its bytes, a bit of it, an enumeration and its integer, and
   a nested structure whose gap bits only the word over it sets. A copy of the nested structure
   carries those gap bits into another overlay. Texts and an array of texts lie beside the shared
   bits. A retained overlay, an array of overlays, a structure holding one and a function's local
   overlay take the copies, restarts and frames of the flat store. *)
TYPE Mode : (Idle, Running, Stopped)
END_TYPE

TYPE Flags :
STRUCT
    enabled : BOOL;
    level : BYTE;
END_STRUCT
END_TYPE

TYPE Packet : STRUCT OVERLAP
    value32 AT %B0 : UDINT;
    bytes AT %B0 : ARRAY[0..3] OF BYTE;
    flag AT %X0.0 : BOOL;
    status AT %B4 : Flags;
    raw AT %B4 : UINT;
    mode AT %B6 : Mode;
    mode_raw AT %B6 : INT;
    label AT %B8 : STRING[8];
    names AT %B16 : ARRAY[1..2] OF STRING[4];
END_STRUCT; END_TYPE

TYPE Small : STRUCT OVERLAP
    whole AT %B0 : UINT;
    high AT %B1 : BYTE;
END_STRUCT; END_TYPE

TYPE Frame :
STRUCT
    head : Small;
    count : INT;
END_STRUCT
END_TYPE

VAR_GLOBAL
    ticks : DINT := DINT#0;
END_VAR

VAR_GLOBAL RETAIN
    kept : Packet;
END_VAR

FUNCTION HighByte : BYTE
VAR_INPUT
    value : UINT;
END_VAR
VAR
    view : Small;
END_VAR
view.whole := value;
HighByte := view.high;

END_FUNCTION
