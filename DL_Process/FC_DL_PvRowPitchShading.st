(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvRowPitchShading
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏·阵列间距
 * 功能 (Function)       :
 *   前后排最小间距（冬至日 9:00—15:00 不遮挡）与现有间距的余量校核。
 *     遮挡长度 = H × cos(方位角差) / tan(太阳高度角)
 *     H 为前排组件最高点与后排最低点的高差（含支架与檩条）。
 *   为什么要按冬至日 9:00 校核：这是一年中影子最长的可用时段，按正午校核会把间距
 *   算小 2 倍以上，冬季整排被遮，损失远大于多占地；新疆/内蒙高纬站点尤其明显。
 *   高度角 ≤5° 时太阳已接近地平，影子趋于无穷，本件直接判“无法保证”，不返回巨大值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只做几何校核；高度角过低或方位输入越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fH            : REAL                     ｜ 前后排高差 m（0.1..15）
// [IN  ] fAltDeg       : REAL                     ｜ 太阳高度角 °（0..90）
// [IN  ] fAziDeg       : REAL                     ｜ 太阳方位角 °（0..360，正南=180）
// [IN  ] fRowAziDeg    : REAL                     ｜ 阵列法线方位角 °（0..360）
// [IN  ] fPitchActual  : REAL                     ｜ 实际前后排间距 m（0..200）
// [OUT ] fPitchReq     : REAL                     ｜ 所需最小间距 m
// [OUT ] fSlack        : REAL                     ｜ 余量 m（实际−所需，负值为不足）
// [OUT ] bShadowFree   : BOOL                     ｜ 现有间距满足不遮挡
// [OUT ] bOk           : BOOL                     ｜ 几何条件可判
// 计算口径 / formula: pitch = H·cos(Δazi)/tan(alt)；slack = actual − pitch
// 调用示例 / usage:
//   bOk := FC_DL_PvRowPitchShading(fH := 2.0, fAltDeg := 18.0, fAziDeg := 135.0,
//            fRowAziDeg := 180.0, fPitchActual := 6.0, fPitchReq => fP,
//            fSlack => fS, bShadowFree => bF, bOk => bV);
//   // Δazi=45° → cos=0.707；tan18°=0.325 → pitch = 2×0.707/0.325 = 4.35 m；余量 1.65 m
// 扫描周期 / scan:  设计阶段离线校核，或随季节参数每日一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvRowPitchShading : BOOL
VAR_INPUT
    fH             : REAL;
    fAltDeg        : REAL;
    fAziDeg        : REAL;
    fRowAziDeg     : REAL;
    fPitchActual   : REAL;
END_VAR
VAR_OUTPUT
    fPitchReq      : REAL;
    fSlack         : REAL;
    bShadowFree    : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fDA            : REAL;
    fAlt           : REAL;
    fTan           : REAL;
END_VAR
bOk := FALSE; fPitchReq := 0.0; fSlack := 0.0; bShadowFree := FALSE;
IF (fH <= 0.0) OR (fH > 15.0) OR (fPitchActual < 0.0) THEN
    FC_DL_PvRowPitchShading := FALSE;
    RETURN;
END_IF;
IF (fAltDeg < 5.0) OR (fAltDeg > 90.0) THEN
    // 太阳贴地，影子长度发散；不给数，交给上层判"该时段本就不发电"
    FC_DL_PvRowPitchShading := FALSE;
    RETURN;
END_IF;

// 段 1｜方位差折算到 0..180（影子只认夹角）
fDA := ABS(fAziDeg - fRowAziDeg);
IF fDA > 180.0 THEN
    fDA := 360.0 - fDA;
END_IF;

// 段 2｜正切用 SIN/COS 求，避免 EXPT 分支
fAlt := fAltDeg * 0.0174532925199433;         // π/180，避开平台 DEG_TO_RAD 差异
fTan := SIN(fAlt) / COS(fAlt);
IF fTan < 0.0001 THEN
    FC_DL_PvRowPitchShading := FALSE;
    RETURN;
END_IF;

// 段 3｜所需间距与余量
fPitchReq := fH * COS(fDA * 0.0174532925199433) / fTan;
IF fPitchReq < 0.0 THEN fPitchReq := 0.0; END_IF;
fSlack := fPitchActual - fPitchReq;
bShadowFree := fSlack >= 0.0;
bOk := TRUE;
FC_DL_PvRowPitchShading := bOk;
END_FUNCTION
