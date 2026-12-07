(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationResidenceTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   浮选作业总停留时间（按矿浆流量计，含充气系数修正）：
 *      t = ΣV / Q · 60 / k_a。充气系数 k_a>1 表示气泡占据体积，实际矿浆停留被压缩，
 *      这是高充气强度浮选机"看着容积够、实际时间不够"的根因。
 *      粗选 3~8 min、扫选 10~15 min 为常见带，低于下限回收率必掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 单槽有效容积 m³、槽数、矿浆流量 m³/h、充气系数（1.0~1.3）
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCellVolM3       : REAL                       ｜ 单槽有效容积 m³
// [IN  ] nCellCount       : INT                        ｜ 串联槽数
// [IN  ] fPulpFlowM3h     : REAL                       ｜ 矿浆流量 m³/h
// [IN  ] fAirFactor       : REAL                       ｜ 充气系数（≥1）
// [IN  ] fTimeMinRequired : REAL                       ｜ 该作业要求停留时间 min
// [OUT ] fTotalVolM3      : REAL                       ｜ 总有效容积 m³
// [OUT ] fResidenceMin    : REAL                       ｜ 实际停留时间 min
// [OUT ] bShortTime       : BOOL                       ｜ 停留时间不足
// [LOC ] nKa              : REAL                       ｜ 钳位后的充气系数
// 计算口径 / formula: Vt=V·n；t=60·Vt/(Q·ka)；粗选 3~8、扫选 10~15 min
// 调用示例 / usage:
//   bOk := FC_DL_FlotationResidenceTimeCalc(fCellVolM3 := 16.0, nCellCount := 8,
//           fPulpFlowM3h := 640.0, fAirFactor := 1.0, fTimeMinRequired := 10.0,
//           fTotalVolM3 => fVt, fResidenceMin => fTm, bShortTime => bS);
//   // 期望输出: fVt=128 fTm=12.00 bS=False
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FlotationResidenceTimeCalc : BOOL
VAR_INPUT
    fCellVolM3       : REAL                      ;  // 单槽有效容积 m³ / Cell effective volume
    nCellCount       : INT                       ;  // 串联槽数 / Number of cells
    fPulpFlowM3h     : REAL                      ;  // 矿浆流量 m³/h / Pulp flow rate
    fAirFactor       : REAL                      ;  // 充气系数（≥1） / Aeration volume factor
    fTimeMinRequired : REAL                      ;  // 该作业要求停留时间 min / Required residence time
END_VAR
VAR_OUTPUT
    fTotalVolM3      : REAL                      ;  // 总有效容积 m³ / Total effective volume
    fResidenceMin    : REAL                      ;  // 实际停留时间 min / Actual residence time
    bShortTime       : BOOL                      ;  // 停留时间不足 / Residence too short
END_VAR
VAR
    nKa              : REAL                      ;  // 钳位后的充气系数 / Clamped aeration factor
END_VAR

IF (fCellVolM3 <= 0.0) OR (nCellCount <= 0) OR (fPulpFlowM3h <= 0.0) THEN
    fTotalVolM3 := 0.0; fResidenceMin := 0.0; bShortTime := TRUE;
    FC_DL_FlotationResidenceTimeCalc := FALSE;
    RETURN;
END_IF;

nKa := fAirFactor;
IF nKa < 1.0 THEN nKa := 1.0; END_IF;

fTotalVolM3  := fCellVolM3 * INT_TO_REAL(nCellCount);
fResidenceMin := 60.0 * fTotalVolM3 / (fPulpFlowM3h * nKa);

bShortTime := fResidenceMin < fTimeMinRequired;

FC_DL_FlotationResidenceTimeCalc := bShortTime = FALSE;

END_FUNCTION
