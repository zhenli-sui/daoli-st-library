(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialIeee754Decode
 * 类型 (Type)           : FC（通信：IEEE754 单精度位域 → 数值 + 异常分类）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 现场收到的 32 位字是不是合法浮点、有没有非规格化、
 *                         是不是 NaN，靠"直接强转"查不出来——多数 PLC 强转不校验
 *                         位域，NaN 会带着垃圾尾数一路传进控制环，表现为"偶发跳变"。
 *                         本件按 IEEE754 位域逐步还原：符号位、8 位偏置阶码、23 位
 *                         尾数，输出数值、分类码（0 零 / 1 非规格化 / 2 规格化 /
 *                         3 无穷 / 4 NaN）、最小间隔 ULP，供上层决定丢弃、钳位或报警。
 *                         现场价值：把"浮点通信偶发跳变"变成可分类的位域事实。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 754-2019 第 3.3/3.4 节
 *                         （binary32 格式、偏置阶码、非规格化数）与 IEC 61131-3
 *                         数据表示独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输入为**协议侧原始 32 位字**（字序由上层用
 *                         SerialWordOrderSniff 判定后再传入）。NaN/无穷时 rValue
 *                         置 0 且 bValid 仍为 TRUE（"解析成功但值不可用"），
 *                         调用方必须看 nClass 而不是只看 bValid。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwRaw      : DWORD ｜ 协议侧原始 32 位字
// [OUT  ] rValue     : REAL  ｜ 解析结果（NaN/无穷时为 0.0）
// [OUT  ] nClass     : INT   ｜ 0 零 1 非规格化 2 规格化 3 无穷 4 NaN
// [OUT  ] bSign      : BOOL  ｜ 符号位（负数为 TRUE，含 −0）
// [OUT  ] nExpRaw    : INT   ｜ 原始阶码 0~255（未减偏置）
// [OUT  ] dwMantissa : DWORD ｜ 23 位尾数字段（NaN 时即 payload）
// [OUT  ] rUlp       : REAL  ｜ 该阶的最小间隔（量化步长）
// [OUT  ] bValid     : BOOL  ｜ 位域可解析（与数值是否可用于控制无关）
// 调用示例 / usage: nRc := FC_DL_SerialIeee754Decode(dwRaw := dwReg32,
//     rValue => rFlow, nClass => nCls, bSign => bNeg, nExpRaw => nExp,
//     dwMantissa => dwMan, rUlp => rUlp, bValid => bOk);
//   IF bOk AND (nCls >= 3) THEN 丢弃本帧并记"浮点非法(类=3/4)" END_IF
//   IF bOk AND (nCls = 1) THEN 提示"接近量程下限，精度已损失" END_IF
// 扫描周期 / scan:   纯函数，无状态；随报文解析调用（10~500ms 均可），
//                    单次最多 2 次 EXPT，耗时可忽略
// 运行环境 / env:   IEC 61131-3 标准 ST；只需 DWORD 移位与整↔实转换，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialIeee754Decode : INT
VAR_INPUT
    dwRaw : DWORD;
END_VAR
VAR_OUTPUT
    rValue     : REAL;
    nClass     : INT;
    bSign      : BOOL;
    nExpRaw    : INT;
    dwMantissa : DWORD;
    rUlp       : REAL;
    bValid     : BOOL;
END_VAR
VAR
    nTop  : INT;
    rFrac : REAL;
    nE    : INT;
END_VAR

FC_DL_SerialIeee754Decode := 0;
rValue := 0.0;
nClass := 0;
bSign := FALSE;
nExpRaw := 0;
dwMantissa := 0;
rUlp := 0.0;
bValid := FALSE;

(* 1) 符号与阶码：右移 23 位后只剩 9 位 = 符号(1) + 阶码(8)，用 256 分界 *)
nTop := DWORD_TO_INT(SHR(dwRaw, 23));
IF nTop >= 256 THEN
    bSign := TRUE;
    nExpRaw := nTop - 256;
ELSE
    bSign := FALSE;
    nExpRaw := nTop;
END_IF

(* 2) 尾数：左移 9 位再右移 9 位清掉符号与阶码，避免大常数掩码写错 *)
dwMantissa := SHR(SHL(dwRaw, 9), 9);
rFrac := DINT_TO_REAL(DWORD_TO_DINT(dwMantissa)) / 8388608.0;

(* 3) 五类分流 *)
IF nExpRaw = 255 THEN
    IF dwMantissa = 0 THEN
        nClass := 3;                       (* 无穷 *)
    ELSE
        nClass := 4;                       (* NaN，尾数字段即 payload *)
    END_IF
    rValue := 0.0;
    rUlp := 0.0;
    bValid := TRUE;

ELSIF nExpRaw = 0 THEN
    IF dwMantissa = 0 THEN
        nClass := 0;                       (* ±0（含 −0，靠 bSign 区分） *)
        rValue := 0.0;
    ELSE
        nClass := 1;                       (* 非规格化：隐式整数位为 0 *)
        rValue := rFrac * EXPT(2.0, -126.0);
    END_IF
    rUlp := EXPT(2.0, -149.0);
    bValid := TRUE;

ELSE
    nClass := 2;
    nE := nExpRaw - 127;
    rValue := (1.0 + rFrac) * EXPT(2.0, INT_TO_REAL(nE));
    rUlp := EXPT(2.0, INT_TO_REAL(nE - 23));
    bValid := TRUE;
END_IF

(* 4) 只在有限值上加符号；NaN/无穷保持 0，避免把符号位带进控制量 *)
IF bSign AND (nClass <= 2) THEN
    rValue := -rValue;
END_IF

END_FUNCTION
