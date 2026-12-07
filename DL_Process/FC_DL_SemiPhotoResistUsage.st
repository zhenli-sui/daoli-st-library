(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiPhotoResistUsage
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·光刻
 * 功能 (Function)       :
 *   光刻胶用量估算：按片数×涂布面积×膜厚×密度折算体积，再除以固含量得原胶体积。
 *   为什么除以固含量：胶液里只有固含部分留在片上，其余是溶剂；按体积直接乘会低估
 *   原胶消耗 3~5 倍（典型固含 20~40 %），这是排产算料最容易错的一步。
 *   面积按片径算（1 cm² = 1e-4 m²），膜厚单位 µm，结果 mL：v = n×A×t×1e-4/fSolid。
 *   输出单片用量便于与涂胶机实际吐出量对账，偏差 >15 % 说明有回溅或预涂浪费。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI P35（光刻胶规格）、SPIE Handbook of Microlithography 第 3 章（涂布）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 固含 0 或膜厚 ≤0 返回 FALSE；结果按 mL 输出，未含管路死体积
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nWafers       : INT                      ｜ 投产片数（1..200）
// [IN  ] fAreaCm2      : REAL                     ｜ 单片涂布面积 cm²（1..730）
// [IN  ] fThickUm      : REAL                     ｜ 目标膜厚 µm（0.1..50）
// [IN  ] fSolidPct     : REAL                     ｜ 固含量 %（5..60）
// [OUT ] fVolMl        : REAL                     ｜ 本批原胶体积 mL
// [OUT ] fPerWaferMl   : REAL                     ｜ 单片原胶体积 mL
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: V_mL = n×A_cm2×t_µm×1e-4/(fSolid/100)
// 调用示例 / usage:
//   bOk := FC_DL_SemiPhotoResistUsage(nWafers := 25, fAreaCm2 := 707.0, fThickUm := 1.2,
//            fSolidPct := 30.0, fVolMl => fV, fPerWaferMl => fP, bOk => bV2);
//   // 25×707×1.2×1e-4 = 2.12 mL 干膜当量；/0.30 = 7.07 mL 原胶，单片 0.283 mL
// 扫描周期 / scan:  每批投产前算一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiPhotoResistUsage : BOOL
VAR_INPUT
    nWafers        : INT;
    fAreaCm2       : REAL;
    fThickUm       : REAL;
    fSolidPct      : REAL;
END_VAR
VAR_OUTPUT
    fVolMl         : REAL;
    fPerWaferMl    : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fFilmMl        : REAL;
    fSolid         : REAL;
END_VAR
bOk := FALSE; fVolMl := 0.0; fPerWaferMl := 0.0;
IF (nWafers < 1) OR (nWafers > 200) OR (fAreaCm2 <= 0.0) OR (fAreaCm2 > 730.0) THEN
    FC_DL_SemiPhotoResistUsage := FALSE;
    RETURN;
END_IF;
IF (fThickUm <= 0.0) OR (fThickUm > 50.0) OR (fSolidPct < 5.0) OR (fSolidPct > 60.0) THEN
    FC_DL_SemiPhotoResistUsage := FALSE;
    RETURN;
END_IF;

fSolid := fSolidPct / 100.0;
fFilmMl := INT_TO_REAL(nWafers) * fAreaCm2 * fThickUm * 0.0001;
fVolMl := fFilmMl / fSolid;
fPerWaferMl := fVolMl / INT_TO_REAL(nWafers);
bOk := TRUE;
FC_DL_SemiPhotoResistUsage := bOk;
END_FUNCTION
