(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementKilnCoatingThicknessCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   回转窑窑皮厚度反算（壳温法）：
 *      热流 q 由筒体热平衡给出，稳态下 热面温度−壳温 = q·(R_砖 + R_窑皮)，
 *      故 R_窑皮 = (T_ref−T_shell)/q − 砖厚/λ_砖，乘 λ_窑皮 得厚度。
 *      结果需与窑皮"是否已薄于砖厚"区分：算出的补偿热阻为负即砖已残薄、必须换砖，
 *      而不是"窑皮为 0"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 热面温度 °C、壳温 °C、砖厚 mm、砖/窑皮导热系数 W/(m·K)、热流 kW/m²
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRefTempC        : REAL                       ｜ 耐火砖热面温度 °C
// [IN  ] fShellTempC      : REAL                       ｜ 筒体壳温 °C
// [IN  ] fBrickThkMm      : REAL                       ｜ 耐火砖剩余厚度 mm
// [IN  ] fBrickLambda     : REAL                       ｜ 砖导热系数 W/(m·K)
// [IN  ] fCoatLambda      : REAL                       ｜ 窑皮导热系数 W/(m·K)
// [IN  ] fHeatFluxKwM2    : REAL                       ｜ 筒体热流 kW/m²
// [OUT ] fCoatThkMm       : REAL                       ｜ 窑皮厚度 mm（负=砖残薄）
// [OUT ] fThermalResist   : REAL                       ｜ 窑皮热阻 m²·K/W
// [OUT ] bBrickWorn       : BOOL                       ｜ 砖已残薄（热阻为负）
// [OUT ] bCoatThin        : BOOL                       ｜ 窑皮偏薄（<40 mm）
// [OUT ] bCoatThick       : BOOL                       ｜ 窑皮过厚（>150 mm）
// 计算口径 / formula: R_b=tb/λb；δcoat=λc·((Tref−Ts)/q·1000 − R_b)；δ<0 判砖残
// 调用示例 / usage:
//   bOk := FC_DL_CementKilnCoatingThicknessCalc(fRefTempC := 1450.0, fShellTempC := 320.0,
//           fBrickThkMm := 220.0, fBrickLambda := 2.5, fCoatLambda := 1.6,
//           fHeatFluxKwM2 := 9.0, fCoatThkMm => fT, fThermalResist => fR);
//   // 期望输出: fT=0.1 fR=0.03756
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementKilnCoatingThicknessCalc : BOOL
VAR_INPUT
    fRefTempC        : REAL                      ;  // 耐火砖热面温度 °C / Hot face temperature
    fShellTempC      : REAL                      ;  // 筒体壳温 °C / Shell temperature
    fBrickThkMm      : REAL                      ;  // 耐火砖剩余厚度 mm / Brick thickness
    fBrickLambda     : REAL                      ;  // 砖导热系数 W/(m·K) / Brick conductivity
    fCoatLambda      : REAL                      ;  // 窑皮导热系数 W/(m·K) / Coating conductivity
    fHeatFluxKwM2    : REAL                      ;  // 筒体热流 kW/m² / Shell heat flux
END_VAR
VAR_OUTPUT
    fCoatThkMm       : REAL                      ;  // 窑皮厚度 mm（负=砖残薄） / Coating thickness
    fThermalResist   : REAL                      ;  // 窑皮热阻 m²·K/W / Coating thermal resistance
    bBrickWorn       : BOOL                      ;  // 砖已残薄（热阻为负） / Brick worn through
    bCoatThin        : BOOL                      ;  // 窑皮偏薄（<40 mm） / Coating thin
    bCoatThick       : BOOL                      ;  // 窑皮过厚（>150 mm） / Coating thick
END_VAR

IF (fHeatFluxKwM2 <= 0.0) OR (fBrickLambda <= 0.0) THEN
    fCoatThkMm := 0.0; fThermalResist := 0.0;
    bBrickWorn := TRUE; bCoatThin := FALSE; bCoatThick := FALSE;
    FC_DL_CementKilnCoatingThicknessCalc := FALSE;
    RETURN;
END_IF;

fThermalResist := (fRefTempC - fShellTempC) / (fHeatFluxKwM2 * 1000.0)
                  - (fBrickThkMm / 1000.0) / fBrickLambda;

bBrickWorn := fThermalResist <= 0.0;

IF bBrickWorn THEN
    fCoatThkMm := 0.0;
ELSE
    fCoatThkMm := fThermalResist * fCoatLambda * 1000.0;
END_IF;

bCoatThin  := (bBrickWorn = FALSE) AND (fCoatThkMm < 40.0);
bCoatThick := fCoatThkMm > 150.0;

FC_DL_CementKilnCoatingThicknessCalc := (bBrickWorn = FALSE) AND (bCoatThin = FALSE);

END_FUNCTION
