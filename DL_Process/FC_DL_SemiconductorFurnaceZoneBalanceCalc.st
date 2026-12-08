(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorFurnaceZoneBalanceCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·扩散炉
 * 功能 (Function)       :
 *   扩散炉多温区均衡度评估：算区均温与区间极差。
 *     spread = max(Ti) − min(Ti)
 *   为什么极差比标准差重要：炉管恒温区要求 ±0.5 ℃，极差直接对应片内氧化层厚偏差
 *   （约 0.6 nm/℃）；标准差会因区数少而低估两端偏差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 三区为一组；五区炉可串联两次调用，取较大极差
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fZone1C        : REAL                     ｜ 1 区温度 ℃（200..1300）
// [IN  ] fZone2C        : REAL                     ｜ 2 区温度 ℃（200..1300）
// [IN  ] fZone3C        : REAL                     ｜ 3 区温度 ℃（200..1300）
// [IN  ] fTolC          : REAL                     ｜ 允许极差 ℃（0.1..20）
// [OUT ] fAvgC          : REAL                     ｜ 区均温 ℃
// [OUT ] fSpreadC       : REAL                     ｜ 区间极差 ℃
// [OUT ] bOk            : BOOL                     ｜ 极差合格
// [LOC ] fMax           : REAL                     ｜ 最高区温
// [LOC ] fMin           : REAL                     ｜ 最低区温
// 计算口径 / formula:
//   spread = max(T1,T2,T3) − min(T1,T2,T3)；avg = 均值
// 调用示例 / usage:
//   r := FC_DL_SemiconductorFurnaceZoneBalanceCalc(fZone1C := 812.0, fZone2C := 798.0, fZone3C := 805.0,
//                fTolC := 8.0, fAvgC => 805.0, fSpreadC => 14.0,
//                bOk => FALSE);
//   // 812/798/805 ℃ → 均温 805 ℃、极差 14 ℃，8 ℃ 容差内不合格 → fAvgC=805.0；fSpreadC=14.0；bOk=FALSE
// 扫描周期 / scan:  每 1 s 调用（热态稳定判定 10 min 平均）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorFurnaceZoneBalanceCalc : BOOL
VAR_INPUT
    fZone1C        : REAL                      ;  // 1 区温度 ℃（200..1300） / zone 1
    fZone2C        : REAL                      ;  // 2 区温度 ℃（200..1300） / zone 2
    fZone3C        : REAL                      ;  // 3 区温度 ℃（200..1300） / zone 3
    fTolC          : REAL                      ;  // 允许极差 ℃（0.1..20） / allowed spread
END_VAR
VAR_OUTPUT
    fAvgC          : REAL                      ;  // 区均温 ℃ / average
    fSpreadC       : REAL                      ;  // 区间极差 ℃ / spread
    bOk            : BOOL                      ;  // 极差合格 / spread ok
END_VAR
VAR
    fMax           : REAL                      ;  // 最高区温 / max zone
    fMin           : REAL                      ;  // 最低区温 / min zone
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fAvgC := (fZone1C + fZone2C + fZone3C) / 3.0;

fMax := fZone1C;
IF fZone2C > fMax THEN fMax := fZone2C; END_IF;
IF fZone3C > fMax THEN fMax := fZone3C; END_IF;

fMin := fZone1C;
IF fZone2C < fMin THEN fMin := fZone2C; END_IF;
IF fZone3C < fMin THEN fMin := fZone3C; END_IF;

fSpreadC := fMax - fMin;
bOk := fSpreadC <= fTolC;

FC_DL_SemiconductorFurnaceZoneBalanceCalc := bOk;
END_FUNCTION
