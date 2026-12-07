(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoPaintFilmBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·涂装
 * 功能 (Function)       :
 *   涂装干膜厚度核算：耗漆量×固含×转移效率 ÷（面积×干膜密度）。
 *   这是油漆平衡法的正向算法，用一班的耗漆量倒推膜厚，比抽测几个点更能反映整条线，
 *   也正好用于回答“膜厚够不够、漆是不是被多喷了”。
 *   干膜密度必须用干膜值（约 1.4 g/cm³），用湿漆密度（1.1~1.2）会把膜厚算高 20%。
 *   转移效率（TE）是喷涂段最敏感的参数：机器人静电旋杯 65%~80%，手工空气喷枪 35%~50%，
 *   做成输入而不是常量，因为换喷具就要换。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；GB/T 13452.2（漆膜厚度测定）、ISO 12944-5、GB 24409、油漆平衡法（EPA 第 9 版 AP-42 第 4.2 章涂装）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；面积为 0、固含或效率越界返回 FALSE；膜厚上限钳到 500 µm
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPaintUsed_kg : REAL                     ｜ 本班耗漆量 kg（湿漆）
// [IN  ] fArea_m2      : REAL                     ｜ 喷涂面积 m²（车身展开面积）
// [IN  ] fSolidPct     : REAL                     ｜ 体积固含 %（典型 40~50）
// [IN  ] fTransferEff  : REAL                     ｜ 转移效率 0.2~0.95
// [IN  ] fDryDensity   : REAL                     ｜ 干膜密度 g/cm³（典型 1.4）
// [OUT ] fFilm_um      : REAL                     ｜ 核算干膜厚度 µm
// [OUT ] fSolidUsed_kg : REAL                     ｜ 干膜质量 kg
// [OUT ] bInSpec       : BOOL                     ｜ 落在 35~45 µm 常规工艺带
// 计算口径 / formula: m_dry = m_wet×solid×TE；t_um = m_dry(g)/(ρ_dry×A_m2)
// 调用示例 / usage:
//   bOk := FC_DL_AutoPaintFilmBuild(fPaintUsed_kg := 12.0, fArea_m2 := 60.0,
//            fSolidPct := 45.0, fTransferEff := 0.60, fDryDensity := 1.4,
//            fFilm_um => fT, fSolidUsed_kg => fM, bInSpec => bOk2);
//   // m_dry = 12×0.45×0.60 = 3.24 kg；t = 3240/(1.4×60) = 38.6 µm → 落在 35~45 带内
//   // 若 TE 按 0.45 算得 51.4 µm（虚高），会误判“膜厚充足”而实际偏薄
// 扫描周期 / scan:  每班或每批次核算一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoPaintFilmBuild : BOOL
VAR_INPUT
    fPaintUsed_kg  : REAL;
    fArea_m2       : REAL;
    fSolidPct      : REAL;
    fTransferEff   : REAL;
    fDryDensity    : REAL;
END_VAR
VAR_OUTPUT
    fFilm_um       : REAL;
    fSolidUsed_kg  : REAL;
    bInSpec        : BOOL;
END_VAR
VAR
    fMdry          : REAL;
END_VAR
FC_DL_AutoPaintFilmBuild := FALSE;
fFilm_um := 0.0; fSolidUsed_kg := 0.0; bInSpec := FALSE;

// 段 1｜输入域
IF (fPaintUsed_kg <= 0.0) OR (fArea_m2 <= 0.0) THEN
    RETURN;
END_IF;
IF (fSolidPct <= 0.0) OR (fSolidPct > 100.0) THEN
    RETURN;
END_IF;
IF (fTransferEff <= 0.0) OR (fTransferEff > 1.0) THEN
    RETURN;
END_IF;
IF (fDryDensity < 0.8) OR (fDryDensity > 2.5) THEN
    RETURN;
END_IF;

// 段 2｜干膜质量与厚度（g 与 m² 直接给出 µm，系数已并入）
fMdry := fPaintUsed_kg * (fSolidPct / 100.0) * fTransferEff;
fSolidUsed_kg := fMdry;
fFilm_um := fMdry * 1000.0 / (fDryDensity * fArea_m2);
IF fFilm_um > 500.0 THEN
    fFilm_um := 500.0;
END_IF;

// 段 3｜常规工艺带判定（车身中涂/面漆 35~45 µm）
IF (fFilm_um >= 35.0) AND (fFilm_um <= 45.0) THEN
    bInSpec := TRUE;
END_IF;
FC_DL_AutoPaintFilmBuild := TRUE;
END_FUNCTION
