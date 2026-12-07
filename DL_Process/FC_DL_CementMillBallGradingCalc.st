(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementMillBallGradingCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   水泥球磨机装球填充率与比功耗核算：
 *      填充率 φ = 装球量 /(钢球堆密度 × 磨机有效容积)。推荐 φ 0.28~0.35：
 *      低于 0.28 研磨体不足、冲击破碎能力差；高于 0.35 电机过载且料浆"糊球"。
 *      比功耗 kWh/t 由主电机功率除以台时产量得到，是 GB 16780 能耗限额的核算基础。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 磨径 m、磨长 m、装球量 t、钢球堆密度 t/m³、主电机 kW、台时产量 t/h
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMillDiaM        : REAL                       ｜ 磨机有效内径 m
// [IN  ] fMillLenM        : REAL                       ｜ 磨机有效长度 m
// [IN  ] fBallLoadT       : REAL                       ｜ 装球量 t
// [IN  ] fBallBulkT       : REAL                       ｜ 钢球堆密度 t/m³
// [IN  ] fMotorKw         : REAL                       ｜ 主电机功率 kW
// [IN  ] fOutputTph       : REAL                       ｜ 台时产量 t/h
// [OUT ] fVolumeM3        : REAL                       ｜ 有效容积 m³
// [OUT ] fFillRatio       : REAL                       ｜ 填充率 φ
// [OUT ] fSpecPowerKwhT   : REAL                       ｜ 比功耗 kWh/t
// [OUT ] bFillLow         : BOOL                       ｜ 填充率不足（<0.28）
// [OUT ] bFillHigh        : BOOL                       ｜ 填充率过高（>0.35）
// 计算口径 / formula: V=π/4·D²·L；φ=Mball/(ρ·V)；e=kW/Q；φ<0.28 不足，φ>0.35 过载
// 调用示例 / usage:
//   bOk := FC_DL_CementMillBallGradingCalc(fMillDiaM := 4.2, fMillLenM := 13.0,
//           fBallLoadT := 180.0, fBallBulkT := 4.5, fMotorKw := 3200.0, fOutputTph := 110.0,
//           fVolumeM3 => fV, fFillRatio => fPhi, fSpecPowerKwhT => fE, bFillLow => bLow);
//   // 期望输出: fV=180.1 fPhi=0.2221 fE=29.09 bLow=True
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementMillBallGradingCalc : BOOL
VAR_INPUT
    fMillDiaM        : REAL                      ;  // 磨机有效内径 m / Mill effective diameter
    fMillLenM        : REAL                      ;  // 磨机有效长度 m / Mill effective length
    fBallLoadT       : REAL                      ;  // 装球量 t / Ball charge mass
    fBallBulkT       : REAL                      ;  // 钢球堆密度 t/m³ / Ball bulk density
    fMotorKw         : REAL                      ;  // 主电机功率 kW / Main motor power
    fOutputTph       : REAL                      ;  // 台时产量 t/h / Mill output
END_VAR
VAR_OUTPUT
    fVolumeM3        : REAL                      ;  // 有效容积 m³ / Effective volume
    fFillRatio       : REAL                      ;  // 填充率 φ / Fill ratio
    fSpecPowerKwhT   : REAL                      ;  // 比功耗 kWh/t / Specific power
    bFillLow         : BOOL                      ;  // 填充率不足（<0.28） / Fill ratio low
    bFillHigh        : BOOL                      ;  // 填充率过高（>0.35） / Fill ratio high
END_VAR

IF (fMillDiaM <= 0.0) OR (fMillLenM <= 0.0) OR (fBallBulkT <= 0.0) THEN
    fVolumeM3 := 0.0; fFillRatio := 0.0; fSpecPowerKwhT := 0.0;
    bFillLow := FALSE; bFillHigh := FALSE;
    FC_DL_CementMillBallGradingCalc := FALSE;
    RETURN;
END_IF;

fVolumeM3 := 3.14159265 / 4.0 * fMillDiaM * fMillDiaM * fMillLenM;
fFillRatio := fBallLoadT / (fBallBulkT * fVolumeM3);

IF fOutputTph > 0.0 THEN
    fSpecPowerKwhT := fMotorKw / fOutputTph;
ELSE
    fSpecPowerKwhT := 0.0;
END_IF;

bFillLow  := fFillRatio < 0.28;
bFillHigh := fFillRatio > 0.35;

FC_DL_CementMillBallGradingCalc := (bFillLow = FALSE) AND (bFillHigh = FALSE);

END_FUNCTION
