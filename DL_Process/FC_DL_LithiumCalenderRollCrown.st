(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCalenderRollCrown
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   辊压机辊身挠度与中高（crown）补偿量：
 *      简支均布载荷 δ = 5qL⁴/(384EI)，I = πD⁴/64，q 为线载荷 N/mm。
 *      为什么要算中高：辊压后极片横向厚度呈"中间厚、两边薄"，根因是辊身弯曲，
 *      中高量必须等于工作线载荷下的挠度，否则横向压实密度差会直接变成析锂与循环跳水。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 辊宽 mm、线载荷 N/mm、辊径 mm、弹性模量 MPa(=N/mm²)
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRollWidthMm   : REAL                       ｜ 辊面宽度 mm
// [IN  ] fLineLoadNmm   : REAL                       ｜ 线载荷 N/mm
// [IN  ] fRollDiaMm     : REAL                       ｜ 辊径 mm
// [IN  ] fModulusMpa    : REAL                       ｜ 辊材弹性模量 MPa
// [OUT ] fDeflUm        : REAL                       ｜ 辊身最大挠度 μm
// [OUT ] fCrownPerM     : REAL                       ｜ 单位辊宽中高 µm/m
// [OUT ] bExcess        : BOOL                       ｜ 挠度 > 300 µm（需磨中高）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fInertia       : REAL                       ｜ 截面惯性矩 mm⁴
// [LOC ] fDeflMm        : REAL                       ｜ 挠度 mm
// 计算口径 / formula: I=πD⁴/64；δ=5qL⁴/(384EI)；crown_µm=δ·1000
// 调用示例 / usage:
//   bV := FC_DL_LithiumCalenderRollCrown(fRollWidthMm := 1500.0, fLineLoadNmm := 1000.0,
//                 fRollDiaMm := 400.0, fModulusMpa := 210000.0,
//                 fDeflUm => fD, fCrownPerM => fC, bExcess => bE, bOk => bOk);
//         // I=1.2566e9 mm⁴；δ≈0.250 mm；中高 ≈ 250 µm；166.6 µm/m
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumCalenderRollCrown : BOOL
VAR_INPUT
    fRollWidthMm   : REAL                      ;  // 辊面宽度 mm / Roll face width
    fLineLoadNmm   : REAL                      ;  // 线载荷 N/mm / Line load
    fRollDiaMm     : REAL                      ;  // 辊径 mm / Roll diameter
    fModulusMpa    : REAL                      ;  // 辊材弹性模量 MPa / Roll elastic modulus
END_VAR
VAR_OUTPUT
    fDeflUm        : REAL                      ;  // 辊身最大挠度 μm / Maximum roll deflection
    fCrownPerM     : REAL                      ;  // 单位辊宽中高 µm/m / Crown per metre of face width
    bExcess        : BOOL                      ;  // 挠度 > 300 µm（需磨中高） / Crown grinding required
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fInertia       : REAL                      ;  // 截面惯性矩 mm⁴ / Second moment of area
    fDeflMm        : REAL                      ;  // 挠度 mm / Deflection in millimetres
END_VAR
VAR CONSTANT
    DL_PI                : REAL       := 3.14159265    ;  // 圆周率 / Pi
    DL_CL_UM             : REAL       := 300.0         ;  // 挠度告警阈值 μm / Deflection alert threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumCalenderRollCrown := FALSE;
bOk := FALSE; bExcess := FALSE;
fDeflUm := 0.0; fCrownPerM := 0.0;

(* 段 1：全域闸 *)
IF (fRollWidthMm < 300.0) OR (fRollWidthMm > 2200.0) THEN RETURN; END_IF;  // 辊宽越界 / Width out of range
IF (fLineLoadNmm < 50.0) OR (fLineLoadNmm > 4000.0) THEN RETURN; END_IF;   // 线载越界 / Line load out of range
IF (fRollDiaMm < 150.0) OR (fRollDiaMm > 900.0) THEN RETURN; END_IF;       // 辊径越界 / Diameter out of range
IF (fModulusMpa < 150000.0) OR (fModulusMpa > 240000.0) THEN RETURN; END_IF; // 模量越界 / Modulus out of range

(* 段 2：惯性矩与挠度 *)
fInertia := DL_PI * fRollDiaMm * fRollDiaMm * fRollDiaMm * fRollDiaMm / 64.0;
IF fInertia <= 0.0 THEN RETURN; END_IF;                                    // 防除零 / Division guard
fDeflMm := 5.0 * fLineLoadNmm * fRollWidthMm * fRollWidthMm * fRollWidthMm * fRollWidthMm
           / (384.0 * fModulusMpa * fInertia);
fDeflUm := fDeflMm * 1000.0;
fCrownPerM := fDeflUm / (fRollWidthMm / 1000.0);                           // µm per metre / 单位辊宽

bExcess := fDeflUm > DL_CL_UM;
bOk := TRUE;
FC_DL_LithiumCalenderRollCrown := bOk;

END_FUNCTION
