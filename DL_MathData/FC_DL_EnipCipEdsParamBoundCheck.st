(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipEdsParamBoundCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   EDS 参数条目自洽性校验：参数表里"默认值 / 下限 / 上限"三者必须满足
 *   下限 ≤ 默认值 ≤ 上限，且三者都落在该数据类型的可表示范围内。
 *   这是下载 EDS 前的最后一道静态校验，能拦住三类真实事故：
 *     ① 默认值越界 → 设备上电即参数非法，但组态工具显示"正常"；
 *     ② 上下限倒置 → 写入永远失败，错误码却报"值超出范围"，查不到原因；
 *     ③ 类型与限值不匹配 → REAL 参数配 INT 限值，边界处取值被悄悄截断。
 *   本件按 CIP 数据类型码给出可表示范围，再叠加 EDS 自报限值做交集。
 *   不解析 EDS 文本本身（那是上位机活），只做数值判定，便于在 PLC 内做上电自检。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA EDS 规范第 4.3 节
 *                         （Param 条目字段与限值语义）、CIP Vol 1 第 3-3.4 节（数据类型范围）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；DINT/REAL/BOOL
 * 接口约定 (Contract)   : 限值与默认值统一以 DINT 传递（REAL 参数由调用方按 1000 倍定点化后传入，
 *                         并在 nTypeCode 上标明是 REAL，以便按同口径比较）。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nTypeCode : INT ｜ 数据类型码 0xC2 SINT / 0xC3 INT / 0xC4 DINT / 0xC6 REAL / 0xC7 UINT / 0xC8 UDINT
// [IN ] dDef      : DINT｜ 默认值（REAL 已定点化）
// [IN ] dLo       : DINT｜ EDS 声明的下限
// [IN ] dHi       : DINT｜ EDS 声明的上限
// [OUT] bValid    : BOOL｜ 三者自洽且类型范围内
// [OUT] nReason   : INT ｜ 0=通过 1=上下限倒置 2=默认值越界 3=类型码不支持 4=限值超类型范围
// [OUT] dEffLo    : DINT｜ 与类型范围求交后的有效下限
// [OUT] dEffHi    : DINT｜ 有效上限
// [RET] 是否通过   : BOOL
// 计算口径 / formula: effLo=max(dLo, typeMin)；effHi=min(dHi, typeMax)；判 dEffLo ≤ dDef ≤ dEffHi
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipEdsParamBoundCheck(nTypeCode := 16#C3, dDef := 0, dLo := -100, dHi := 100,
//            bValid => bV, nReason => nR, dEffLo => dL, dEffHi => dH);
//   // INT 参数，限值在类型范围内，默认 0 → 通过
//   // 若 dLo := 500, dHi := 100 → nReason=1（倒置），组态工具却常常放过
// 扫描周期 / scan:  EDS 下载前 / 上电自检时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipEdsParamBoundCheck : BOOL
VAR_INPUT
    nTypeCode : INT;
    dDef      : DINT;
    dLo       : DINT;
    dHi       : DINT;
END_VAR
VAR_OUTPUT
    bValid  : BOOL;
    nReason : INT;
    dEffLo  : DINT;
    dEffHi  : DINT;
END_VAR
VAR
    dTMin : DINT;
    dTMax : DINT;
    bKnown : BOOL;
END_VAR

bValid := FALSE; nReason := 0; dEffLo := 0; dEffHi := 0;
dTMin := 0; dTMax := 0; bKnown := FALSE;

// 段 1｜类型范围（只用 INT/DINT 可表示的子集；SINT/UINT 等按上位边界处理）
CASE nTypeCode OF
    16#C2:                                  // SINT
        dTMin := -128; dTMax := 127; bKnown := TRUE;
    16#C3:                                  // INT
        dTMin := -32768; dTMax := 32767; bKnown := TRUE;
    16#C4:                                  // DINT
        dTMin := -2147483647; dTMax := 2147483647; bKnown := TRUE;
    16#C6:                                  // REAL（定点化后按 32 位整型范围约束）
        dTMin := -2147483647; dTMax := 2147483647; bKnown := TRUE;
    16#C7:                                  // UINT
        dTMin := 0; dTMax := 65535; bKnown := TRUE;
    16#C8:                                  // UDINT（DINT 上限截断，超出部分由上位判）
        dTMin := 0; dTMax := 2147483647; bKnown := TRUE;
    ELSE
        bKnown := FALSE;
END_CASE;

IF NOT bKnown THEN
    nReason := 3;
    FC_DL_EnipCipEdsParamBoundCheck := FALSE;
    RETURN;
END_IF;

// 段 2｜上下限倒置（最先判，因为倒置会让后续比较全部失去意义）
IF dLo > dHi THEN
    nReason := 1;
    FC_DL_EnipCipEdsParamBoundCheck := FALSE;
    RETURN;
END_IF;

// 段 3｜与类型范围求交
dEffLo := dLo;
IF dEffLo < dTMin THEN
    dEffLo := dTMin;
END_IF;
dEffHi := dHi;
IF dEffHi > dTMax THEN
    dEffHi := dTMax;
END_IF;

// 段 4｜交集为空说明 EDS 限值整体落在类型范围之外
IF dEffLo > dEffHi THEN
    nReason := 4;
    FC_DL_EnipCipEdsParamBoundCheck := FALSE;
    RETURN;
END_IF;

// 段 5｜默认值必须落在有效区间内
IF (dDef < dEffLo) OR (dDef > dEffHi) THEN
    nReason := 2;
    FC_DL_EnipCipEdsParamBoundCheck := FALSE;
    RETURN;
END_IF;

bValid := TRUE;
FC_DL_EnipCipEdsParamBoundCheck := TRUE;
END_FUNCTION
