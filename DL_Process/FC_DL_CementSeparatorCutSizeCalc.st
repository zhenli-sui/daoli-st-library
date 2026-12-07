(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementSeparatorCutSizeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   O-Sepa 类第三代选粉机切割粒径 d50 与细度分档：
 *      d50 与"风量平方根"成正比、与"转子转速"成反比（离心分级的基本关系），系数 Kc 为设备特征常数。
 *      现场调细度只有两个旋钮：加大风量（粗）或提高转速（细）。分档给出粗/正常/细三态，
 *      避免操作员凭 R45 筛余单点反复试凑。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 风量 m³/h、转速 r/min、特征系数；输出 d50 μm 与三档（1 粗 2 正常 3 细）
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAirFlowM3h      : REAL                       ｜ 选粉风量 m³/h
// [IN  ] fRotorRpm        : REAL                       ｜ 转子转速 r/min
// [IN  ] fKcFactor        : REAL                       ｜ 设备特征系数 μm·r/min per sqrt(m³/h)
// [IN  ] fFeedTph         : REAL                       ｜ 选粉机喂料 t/h
// [IN  ] fFinesTph        : REAL                       ｜ 选粉机成品 t/h
// [OUT ] fD50Um           : REAL                       ｜ 切割粒径 d50 μm
// [OUT ] fCircLoad        : REAL                       ｜ 选粉循环负荷
// [OUT ] iFinenessClass   : INT                        ｜ 细度档 1 粗 2 正常 3 细
// [OUT ] bTooCoarse       : BOOL                       ｜ 偏粗（d50>60 μm）
// [OUT ] bTooFine         : BOOL                       ｜ 偏细（d50<25 μm）
// 计算口径 / formula: d50=Kc·sqrt(Qair)·1000/n；d50>60 粗，<25 细；循环负荷=喂料/成品−1
// 调用示例 / usage:
//   bOk := FC_DL_CementSeparatorCutSizeCalc(fAirFlowM3h := 180000.0, fRotorRpm := 850.0,
//           fKcFactor := 0.09, fFeedTph := 420.0, fFinesTph := 300.0, fD50Um => fD50,
//           fCircLoad => fCL, iFinenessClass => iCls);
//   // 期望输出: fD50=44.9 fCL=0.400 iCls=2
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementSeparatorCutSizeCalc : BOOL
VAR_INPUT
    fAirFlowM3h      : REAL                      ;  // 选粉风量 m³/h / Classifier air flow
    fRotorRpm        : REAL                      ;  // 转子转速 r/min / Rotor speed
    fKcFactor        : REAL                      ;  // 设备特征系数 μm·r/min per sqrt(m³/h) / Cut size coefficient
    fFeedTph         : REAL                      ;  // 选粉机喂料 t/h / Classifier feed rate
    fFinesTph        : REAL                      ;  // 选粉机成品 t/h / Fines output rate
END_VAR
VAR_OUTPUT
    fD50Um           : REAL                      ;  // 切割粒径 d50 μm / Cut size
    fCircLoad        : REAL                      ;  // 选粉循环负荷 / Classifier circulating load
    iFinenessClass   : INT                       ;  // 细度档 1 粗 2 正常 3 细 / Fineness class
    bTooCoarse       : BOOL                      ;  // 偏粗（d50>60 μm） / Too coarse
    bTooFine         : BOOL                      ;  // 偏细（d50<25 μm） / Too fine
END_VAR

IF (fRotorRpm <= 0.0) OR (fAirFlowM3h <= 0.0) OR (fKcFactor <= 0.0) THEN
    fD50Um := 0.0; fCircLoad := 0.0; iFinenessClass := 0;
    bTooCoarse := FALSE; bTooFine := FALSE;
    FC_DL_CementSeparatorCutSizeCalc := FALSE;
    RETURN;
END_IF;

fD50Um := fKcFactor * SQRT(fAirFlowM3h) * 1000.0 / fRotorRpm;

IF fFinesTph > 0.0 THEN
    fCircLoad := fFeedTph / fFinesTph - 1.0;
ELSE
    fCircLoad := 0.0;
END_IF;
IF fCircLoad < 0.0 THEN fCircLoad := 0.0; END_IF;

bTooCoarse := fD50Um > 60.0;
bTooFine   := fD50Um < 25.0;

IF bTooCoarse THEN
    iFinenessClass := 1;
ELSIF bTooFine THEN
    iFinenessClass := 3;
ELSE
    iFinenessClass := 2;
END_IF;

FC_DL_CementSeparatorCutSizeCalc := iFinenessClass = 2;

END_FUNCTION
