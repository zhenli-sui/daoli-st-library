(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumDryRoomDewPointLoad
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   干燥房湿负荷与除湿能耗：
 *      湿负荷 = 新风渗透风量×空气密度×(室外含湿量−室内含湿量) + 人员散湿（0.1 kg/h·人）；
 *      除湿冷量 = 湿负荷×2500/3600（kW，按凝结潜热近似）。
 *      为什么要按含湿量差而不是露点差：露点与含湿量是非线性关系，低露点段差 1 ℃ 对应含湿量差
 *      可能翻倍，按露点线性插值会把 −40 ℃ 房间的除湿负荷低估一半以上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 房间体积 m³、换气次数 1/h、人数、含湿量 kg/kg 干空气、空气密度 kg/m³
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fVolM3         : REAL                       ｜ 房间体积 m³
// [IN  ] fAch           : REAL                       ｜ 换气次数 1/h
// [IN  ] fPeople        : INT                        ｜ 室内人数
// [IN  ] fOutGkg        : REAL                       ｜ 室外含湿量 kg/kg
// [IN  ] fInGkg         : REAL                       ｜ 室内含湿量 kg/kg
// [IN  ] fAirRho        : REAL                       ｜ 空气密度 kg/m³
// [OUT ] fMoistKgH      : REAL                       ｜ 总湿负荷 kg/h
// [OUT ] fDehumKw       : REAL                       ｜ 除湿冷量 kW
// [OUT ] fAirFlowM3h    : REAL                       ｜ 渗透风量 m³/h
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fDx            : REAL                       ｜ 含湿量差 kg/kg
// [LOC ] fPeopleKgH     : REAL                       ｜ 人员散湿 kg/h
// 计算口径 / formula: Q=V·ACH；m=Q·ρ·(x_o−x_i)+0.1·n；P=m·2500/3600
// 调用示例 / usage:
//   bV := FC_DL_LithiumDryRoomDewPointLoad(fVolM3 := 2000.0, fAch := 15.0, fPeople := 20,
//                 fOutGkg := 0.012, fInGkg := 0.002, fAirRho := 1.20,
//                 fMoistKgH => fM, fDehumKw => fP, fAirFlowM3h => fQ, bOk => bOk);
//         // 风量 30000 m³/h；湿负荷 ≈ 362 kg/h；除湿 251 kW
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumDryRoomDewPointLoad : BOOL
VAR_INPUT
    fVolM3         : REAL                      ;  // 房间体积 m³ / Room volume
    fAch           : REAL                      ;  // 换气次数 1/h / Air changes per hour
    fPeople        : INT                       ;  // 室内人数 / Number of occupants
    fOutGkg        : REAL                      ;  // 室外含湿量 kg/kg / Outdoor moisture content
    fInGkg         : REAL                      ;  // 室内含湿量 kg/kg / Indoor moisture content
    fAirRho        : REAL                      ;  // 空气密度 kg/m³ / Air density
END_VAR
VAR_OUTPUT
    fMoistKgH      : REAL                      ;  // 总湿负荷 kg/h / Total moisture load
    fDehumKw       : REAL                      ;  // 除湿冷量 kW / Dehumidification load
    fAirFlowM3h    : REAL                      ;  // 渗透风量 m³/h / Infiltration air flow
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fDx            : REAL                      ;  // 含湿量差 kg/kg / Moisture difference
    fPeopleKgH     : REAL                      ;  // 人员散湿 kg/h / Occupant moisture
END_VAR
VAR CONSTANT
    DL_DRY_LATENT        : REAL       := 2500.0        ;  // 水蒸气凝结潜热 kJ/kg / Latent heat of vaporisation
    DL_DRY_PERSON        : REAL       := 0.1           ;  // 单人散湿 kg/h / Moisture per occupant
    DL_DRY_SEC           : REAL       := 3600.0        ;  // kJ/h → kW / Kilojoule per hour to kilowatt
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumDryRoomDewPointLoad := FALSE;
bOk := FALSE;
fMoistKgH := 0.0; fDehumKw := 0.0; fAirFlowM3h := 0.0;

(* 段 1：全域闸 *)
IF (fVolM3 < 10.0) OR (fVolM3 > 60000.0) THEN RETURN; END_IF;          // 体积越界 / Volume out of range
IF (fAch < 0.5) OR (fAch > 60.0) THEN RETURN; END_IF;                  // 换气越界 / ACH out of range
IF (fPeople < 0) OR (fPeople > 500) THEN RETURN; END_IF;               // 人数越界 / Occupants out of range
IF (fOutGkg < 0.0005) OR (fOutGkg > 0.030) THEN RETURN; END_IF;        // 外含湿越界 / Outdoor out of range
IF (fInGkg < 0.00001) OR (fInGkg >= fOutGkg) THEN RETURN; END_IF;      // 内含湿必须更低 / Indoor must be drier
IF (fAirRho < 1.0) OR (fAirRho > 1.35) THEN RETURN; END_IF;            // 密度越界 / Density out of range

(* 段 2：风量与渗透湿负荷 *)
fAirFlowM3h := fVolM3 * fAch;
fDx := fOutGkg - fInGkg;
fPeopleKgH := INT_TO_REAL(fPeople) * DL_DRY_PERSON;
fMoistKgH := fAirFlowM3h * fAirRho * fDx + fPeopleKgH;

(* 段 3：除湿冷量 *)
fDehumKw := fMoistKgH * DL_DRY_LATENT / DL_DRY_SEC;

bOk := TRUE;
FC_DL_LithiumDryRoomDewPointLoad := bOk;

END_FUNCTION
