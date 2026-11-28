(* ============ DL_Algo / FC_DL_MsaPartVariationCalc ============
   功能：零件间变差 PV = Rbar_p * K3，K3 按件数分段由入参表给，件数闸
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：极差与变差 [mm]，K3 [无量纲]
   表口径：afK3Tab[0] 对应 2 件、afK3Tab[9] 对应 11 件，索引 = 件数 - 2；
        定长数组边界用编译期常量 0 与 9 夹界，禁用动态边界函数
        超域件数按最近端点饱和并置 bSat，绝不越界索引(E037 防护)
   手算回代：Rbar_p=0.8 mm，5 件 → 索引 3，表值 0.4030
        PV = 0.8*0.4030 = 0.3224 mm
   红线：R15 显式定长数组无 VLA 透传；R17 索引用 INT 非浮点；R4 件数闸前置
   错误码：0D01 非有限入参 / 0D02 件数越域已饱和 / 0D03 表值非法
   ============================================================ *)
FUNCTION FC_DL_MsaPartVariationCalc : REAL
VAR_INPUT
    fMeanRange : REAL := 0.0;      // 零件组均值极差 Rbar_p [mm] / mean range across parts
    nPartCnt   : INT := 2;         // 参与研究的零件数 [件] / number of parts
    afK3Tab    : ARRAY[0..9] OF REAL;    // K3 分段表，索引=件数-2 [无量纲] / K3 table by part count
END_VAR
VAR_OUTPUT
    nTabIdx : INT;      // 实际取用的表索引 [索引] / table index actually used
    bSat    : BOOL;     // TRUE=件数越域已饱和 / TRUE when part count saturated
    bOk     : BOOL;     // TRUE=PV 可用 / TRUE when PV usable
    bBad    : BOOL;     // TRUE=本拍故障 / TRUE when fault this scan
    eErr    : UDINT;    // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_TAB_LO : INT := 0;    // 表下界编译期常量 [索引] / compile time lower index
    N_TAB_HI : INT := 9;    // 表上界编译期常量 [索引] / compile time upper index
END_VAR
VAR
    _fK3 : REAL;    // 取用 K3 系数 [无量纲] / K3 coefficient used
    _fPv : REAL;    // 零件间变差 [mm] / part variation
END_VAR
FC_DL_MsaPartVariationCalc := 0.0;    // 返回值预置安全零 / preset safe zero
nTabIdx := 0;        // 索引出口安全值 / safe index
bSat := FALSE;       // 饱和标志预置 / preset saturation FALSE
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 非有限闸：判据取原始入参 R19 *)
IF (fMeanRange <> fMeanRange) OR ((fMeanRange - fMeanRange) <> 0.0) THEN
    eErr := 16#0002_0D01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
IF fMeanRange < 0.0 THEN
    eErr := 16#0002_0D01;    // 极差为负码 / negative range code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 件数闸：索引 = 件数 - 2，先算后夹，夹界用编译期常量 R17 *)
nTabIdx := nPartCnt - 2;
IF nTabIdx < N_TAB_LO THEN
    nTabIdx := N_TAB_LO;     // 下越界饱和 / saturate to lower index
    bSat := TRUE;            // 置饱和标志 / set saturation flag
    eErr := 16#0002_0D02;    // 件数越域信息码 / part count out of range
ELSIF nTabIdx > N_TAB_HI THEN
    nTabIdx := N_TAB_HI;     // 上越界饱和 / saturate to upper index
    bSat := TRUE;            // 置饱和标志 / set saturation flag
    eErr := 16#0002_0D02;    // 件数越域信息码 / part count out of range
END_IF
_fK3 := afK3Tab[nTabIdx];    // 取表值，索引已夹界无越界 / index already clamped
IF (_fK3 <> _fK3) OR ((_fK3 - _fK3) <> 0.0) OR (_fK3 <= 0.0) THEN
    eErr := 16#0002_0D03;    // 表值非法码 / invalid table value
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
_fPv := fMeanRange * _fK3;    // PV = Rbar_p * K3 [mm] / part variation
IF (_fPv <> _fPv) OR ((_fPv - _fPv) <> 0.0) THEN
    eErr := 16#0002_0D01;    // 结果非有限码 / non-finite result code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
FC_DL_MsaPartVariationCalc := _fPv;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                           // 结果可用 / result usable
END_FUNCTION
