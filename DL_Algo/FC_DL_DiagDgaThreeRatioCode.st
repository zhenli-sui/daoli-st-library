(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagDgaThreeRatioCode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   变压器油中溶解气体分析（DGA）三比值法编码（IEC 60599）。
 *   三个比值：C2H2/C2H4、CH4/H2、C2H4/C2H6，各自按阈值编码 0/1/2。
 *   编码组合映射典型故障：局部放电、低能放电、高能放电、热故障（低/中/高）。
 *   气体浓度单位统一 μL/L；任一分母为 0 时该比值按「不可判」处理并置标志，
 *   不拿 0 去做除法——这是现场最常见的错误来源。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60599 三比值法编码表与 GB/T 7252 特征气体判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 六种气体浓度 0..100000 μL/L；输出三个编码与故障类型编号
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rC2h2              : REAL   ｜ 乙炔 C2H2 μL/L
// [IN  ] rC2h4              : REAL   ｜ 乙烯 C2H4 μL/L
// [IN  ] rCh4               : REAL   ｜ 甲烷 CH4 μL/L
// [IN  ] rH2                : REAL   ｜ 氢气 H2 μL/L
// [IN  ] rC2h6              : REAL   ｜ 乙烷 C2H6 μL/L
// [OUT ] nCodeA             : INT    ｜ C2H2/C2H4 编码 0/1/2
// [OUT ] nCodeB             : INT    ｜ CH4/H2 编码 0/1/2
// [OUT ] nCodeC             : INT    ｜ C2H4/C2H6 编码 0/1/2
// [OUT ] nFaultType         : INT    ｜ 0 正常/1 局放/2 低能放电/3 高能放电/4 低温热/5 中温热/6 高温热
// [OUT ] bUndecidable       : BOOL   ｜ 存在分母为零，比值不可判
// [OUT ] bOk                : BOOL   ｜ 计算完成
// 计算口径 / formula: code 0 if ratio<low, 1 if <high, 2 otherwise；fault by (A,B,C) lookup
// 调用示例 / usage:
//   bOk := FC_DL_DiagDgaThreeRatioCode(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagDgaThreeRatioCode : BOOL
VAR_INPUT
    rC2h2          : REAL   ;  // 乙炔 C2H2 μL/L
    rC2h4          : REAL   ;  // 乙烯 C2H4 μL/L
    rCh4           : REAL   ;  // 甲烷 CH4 μL/L
    rH2            : REAL   ;  // 氢气 H2 μL/L
    rC2h6          : REAL   ;  // 乙烷 C2H6 μL/L

END_VAR
VAR_OUTPUT
    nCodeA         : INT    ;  // C2H2/C2H4 编码 0/1/2
    nCodeB         : INT    ;  // CH4/H2 编码 0/1/2
    nCodeC         : INT    ;  // C2H4/C2H6 编码 0/1/2
    nFaultType     : INT    ;  // 0 正常/1 局放/2 低能放电/3 高能放电/4 低温热/5 中温热/6 高温热
    bUndecidable   : BOOL   ;  // 存在分母为零，比值不可判
    bOk            : BOOL   ;  // 计算完成

END_VAR
VAR
    rRatioA        : REAL   ;  // 比值 A
    rRatioB        : REAL   ;  // 比值 B
    rRatioC        : REAL   ;  // 比值 C
END_VAR
VAR CONSTANT
    DL_DGA_EPS           : REAL   := 0.0001     ;  // 分母零判定阈值
    DL_A1                : REAL   := 0.1        ;  // 比值 A 第一阈值
    DL_A2                : REAL   := 3.0        ;  // 比值 A 第二阈值
    DL_B1                : REAL   := 0.1        ;  // 比值 B 第一阈值
    DL_B2                : REAL   := 1.0        ;  // 比值 B 第二阈值
    DL_C1                : REAL   := 1.0        ;  // 比值 C 第一阈值
    DL_C2                : REAL   := 3.0        ;  // 比值 C 第二阈值

END_VAR
    bOk := FALSE;
    bUndecidable := FALSE;
    nCodeA := 0;
    nCodeB := 0;
    nCodeC := 0;
    nFaultType := 0;

    // 分母为零即不可判：直接置标志返回，绝不用 0 做除法
    IF (rC2h4 < DL_DGA_EPS) OR (rH2 < DL_DGA_EPS) OR (rC2h6 < DL_DGA_EPS) THEN
        bUndecidable := TRUE;
        bOk := TRUE;
        FC_DL_DiagDgaThreeRatioCode := bOk;
        RETURN;
    END_IF;

    // 三个比值按 IEC 60599 的固定分子/分母对计算
    rRatioA := rC2h2 / rC2h4;
    rRatioB := rCh4 / rH2;
    rRatioC := rC2h4 / rC2h6;

    // 编码：低于第一阈值=0，介于两阈值=1，高于第二阈值=2
    IF rRatioA < DL_A1 THEN
        nCodeA := 0;
    ELSIF rRatioA < DL_A2 THEN
        nCodeA := 1;
    ELSE
        nCodeA := 2;
    END_IF;

    IF rRatioB < DL_B1 THEN
        nCodeB := 0;
    ELSIF rRatioB < DL_B2 THEN
        nCodeB := 1;
    ELSE
        nCodeB := 2;
    END_IF;

    IF rRatioC < DL_C1 THEN
        nCodeC := 0;
    ELSIF rRatioC < DL_C2 THEN
        nCodeC := 1;
    ELSE
        nCodeC := 2;
    END_IF;

    // 典型组合映射；未列入的组合按"其他/待定"返回 0
    IF (nCodeA = 0) AND (nCodeB = 1) AND (nCodeC = 0) THEN
        nFaultType := 1;   // 局部放电
    ELSIF (nCodeA = 2) AND (nCodeB = 0) AND (nCodeC = 0) THEN
        nFaultType := 2;   // 低能放电
    ELSIF (nCodeA = 2) AND (nCodeB = 0) AND (nCodeC = 1) THEN
        nFaultType := 2;
    ELSIF (nCodeA = 2) AND (nCodeB = 0) AND (nCodeC = 2) THEN
        nFaultType := 3;   // 高能放电
    ELSIF (nCodeA = 2) AND (nCodeB = 2) AND (nCodeC = 2) THEN
        nFaultType := 3;
    ELSIF (nCodeA = 0) AND (nCodeB = 0) AND (nCodeC = 1) THEN
        nFaultType := 4;   // 低温热故障 <150℃
    ELSIF (nCodeA = 0) AND (nCodeB = 2) AND (nCodeC = 0) THEN
        nFaultType := 5;   // 中温热故障 150~300℃
    ELSIF (nCodeA = 0) AND (nCodeB = 2) AND (nCodeC = 1) THEN
        nFaultType := 5;
    ELSIF (nCodeA = 0) AND (nCodeB = 2) AND (nCodeC = 2) THEN
        nFaultType := 6;   // 高温热故障 >300℃
    ELSE
        nFaultType := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagDgaThreeRatioCode := bOk;
END_FUNCTION
