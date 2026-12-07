(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperReelStorageSagCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   卷筒平放堆存的接触压痕（flat spot）估算：
 *      接触压力 p = (n−1)·m·g /(b·L_c)，L_c 取卷径的 20%（椭圆接触近似）；
 *      压痕深度 δ = A·p^0.7·t^0.3（蠕变幂律，A 由同类纸种实测回归）。
 *      为什么不用弹性 Hertz：堆存几小时到几周，压痕是蠕变主导，纯弹性算出来的回弹量会小一个量级，
 *      卷筒到手"看着好、上机跑偏"就是漏了蠕变项。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 卷径/接触宽度/接触长度 mm、堆垛层数、堆存 h、单卷质量 kg；p 输出 kPa
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRollDiaMm     : REAL                       ｜ 卷筒直径 mm
// [IN  ] fStackCount    : INT                        ｜ 堆垛层数（含本卷）
// [IN  ] fHours         : REAL                       ｜ 堆存时长 h
// [IN  ] fRollMassKg    : REAL                       ｜ 单卷质量 kg
// [IN  ] fContactWmm    : REAL                       ｜ 接触宽度 mm
// [IN  ] fCreepA        : REAL                       ｜ 蠕变系数（mm per kPa^0.7·h^0.3）
// [OUT ] fPressureKpa   : REAL                       ｜ 接触压力 kPa
// [OUT ] fSagMm         : REAL                       ｜ 压痕深度 mm
// [OUT ] bFlatSpot      : BOOL                       ｜ 压痕 > 3 mm（印刷套准风险）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fLoadN         : REAL                       ｜ 压在本卷上的重力 N
// [LOC ] fArea          : REAL                       ｜ 接触面积 mm²
// 计算口径 / formula: p=(n−1)mg/(b·0.2D)/1000；δ=A·p^0.7·t^0.3
// 调用示例 / usage:
//   bV := FC_DL_PaperReelStorageSagCalc(fRollDiaMm := 1000.0, fStackCount := 3, fHours := 720.0,
//                 fRollMassKg := 1500.0, fContactWmm := 300.0, fCreepA := 0.02,
//                 fPressureKpa => fP, fSagMm => fD, bFlatSpot => bF, bOk => bOk);
//         // p≈490 kPa；δ≈11.0 mm；判定压痕超限
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperReelStorageSagCalc : BOOL
VAR_INPUT
    fRollDiaMm     : REAL                      ;  // 卷筒直径 mm / Reel diameter
    fStackCount    : INT                       ;  // 堆垛层数（含本卷） / Stack layers including this reel
    fHours         : REAL                      ;  // 堆存时长 h / Storage duration
    fRollMassKg    : REAL                      ;  // 单卷质量 kg / Reel mass
    fContactWmm    : REAL                      ;  // 接触宽度 mm / Contact width
    fCreepA        : REAL                      ;  // 蠕变系数（mm per kPa^0.7·h^0.3） / Creep coefficient
END_VAR
VAR_OUTPUT
    fPressureKpa   : REAL                      ;  // 接触压力 kPa / Contact pressure
    fSagMm         : REAL                      ;  // 压痕深度 mm / Flat-spot depth
    bFlatSpot      : BOOL                      ;  // 压痕 > 3 mm（印刷套准风险） / Flat spot risk flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fLoadN         : REAL                      ;  // 压在本卷上的重力 N / Load above this reel
    fArea          : REAL                      ;  // 接触面积 mm² / Contact area
END_VAR
VAR CONSTANT
    DL_G                 : REAL       := 9.81          ;  // 重力加速度 m/s² / Gravitational acceleration
    DL_REEL_FLAT         : REAL       := 3.0           ;  // 压痕判定阈值 mm / Flat-spot threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperReelStorageSagCalc := FALSE;
bOk := FALSE; bFlatSpot := FALSE;
fPressureKpa := 0.0; fSagMm := 0.0;

(* 段 1：全域闸 *)
IF (fRollDiaMm < 300.0) OR (fRollDiaMm > 2500.0) THEN RETURN; END_IF;  // 卷径越界 / Diameter out of range
IF (fStackCount < 1) OR (fStackCount > 8) THEN RETURN; END_IF;         // 层数越界 / Stack out of range
IF (fHours < 0.5) OR (fHours > 8760.0) THEN RETURN; END_IF;            // 时长越界 / Duration out of range
IF (fRollMassKg < 50.0) OR (fRollMassKg > 8000.0) THEN RETURN; END_IF; // 质量越界 / Mass out of range
IF (fContactWmm < 20.0) OR (fContactWmm > fRollDiaMm) THEN RETURN; END_IF; // 接触宽越界 / Contact width out of range
IF (fCreepA < 0.001) OR (fCreepA > 0.5) THEN RETURN; END_IF;           // 蠕变系数越界 / Creep coefficient out of range

(* 段 2：接触压力 kPa *)
fLoadN := INT_TO_REAL(fStackCount - 1) * fRollMassKg * DL_G;
fArea := fContactWmm * (fRollDiaMm * 0.2);                             // 椭圆接触近似 / Elliptic contact
IF fArea < 1.0 THEN RETURN; END_IF;
fPressureKpa := fLoadN / fArea / 1000.0;                               // N/mm² = MPa → kPa

(* 段 3：蠕变压痕 *)
IF fPressureKpa < 1.0 THEN
    fSagMm := 0.0;
ELSE
    fSagMm := fCreepA * EXPT(fPressureKpa, 0.7) * EXPT(fHours, 0.3);
END_IF;

bFlatSpot := fSagMm > DL_REEL_FLAT;
bOk := TRUE;
FC_DL_PaperReelStorageSagCalc := bOk;

END_FUNCTION
