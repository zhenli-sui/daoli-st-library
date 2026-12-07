(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimTcColdJunctionErr
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·温度测量非理想性
 * 功能 (Function)       :
 *   模拟热电偶"冷端补偿错误"造成的固定偏差。
 *   原理：热电偶测的是**温差**电动势，必须加上冷端（接线端子）温度对应的电动势
 *   才是真实温度。若仪表内部冷端补偿用了一个错误的环境温度（端子板在柜内 45 ℃，
 *   而仪表按 25 ℃ 补偿），偏差就是这 20 ℃ 的差值——注意它是**平行偏移**，
 *   不是比例偏差：整条量程上恒定偏移约 20 ℃（K 型 0.041 mV/℃ 在常用区间近似线性）。
 *   现场误判：这种偏差常被当成"热电偶老化漂移"而反复换探头，换完依旧偏。
 *   用本件可以构造"偏 20 ℃ 但线性度完好"的数据集，验证诊断能否把
 *   "平行偏移（冷端错）"与"斜率偏差（分度号错）"区分开——两者处置完全不同。
 *   本件同时接受"真实冷端温度"与"仪表假设值"，两者相等时偏差为 0（严格直通）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60584-1（热电偶分度表，
 *                         K 型 Seebeck 系数约 41 µV/℃）与冷端补偿原理
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；只模拟偏差，不模拟断线（断线另有件处理）
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable    : BOOL｜ FALSE 时直通
// [IN ] fMeasC     : REAL ｜ 仪表按错误冷端补偿后给出的温度 ℃
// [IN ] fCjActualC : REAL ｜ 端子真实温度 ℃（-20..80）
// [IN ] fCjAssumeC : REAL ｜ 仪表内部假设的冷端温度 ℃（-20..80）
// [IN ] fSeebeckUv : REAL ｜ 该分度号 Seebeck 系数 µV/℃（K 型 41.0）
// [IN ] fUvPerDeg  : REAL ｜ 仪表换算用的 µV/℃（与上值不一致即为"分度号配错"）
// [OUT] fOutC      : REAL ｜ 带偏差的输出温度 ℃
// [OUT] fErrC      : REAL ｜ 偏差 ℃（正=读数偏高）
// [OUT] bCjFault   : BOOL｜ 冷端假设与实际相差 >2 ℃
// [OUT] bTypeFault : BOOL｜ 换算系数不匹配（分度号错），此时偏差随温度线性变化
// [OUT] fSpanErrPct : REAL ｜ 若为分度号错，量程中点处的相对误差 %
// 计算口径 / formula: fErrC = (fCjActualC − fCjAssumeC) × (fSeebeckUv/fUvPerDeg)
// 调用示例 / usage:
//   fbT(bEnable := TRUE, fMeasC := fTmeas, fCjActualC := 45.0, fCjAssumeC := 25.0,
//       fSeebeckUv := 41.0, fUvPerDeg := 41.0, fOutC => fT, fErrC => fE,
//       bCjFault => bCj, bTypeFault => bTy, fSpanErrPct => fSp);
//   // 45−25=20 ℃ 平行偏移；若换算系数用 40.0，则偏差再乘 1.025
// 扫描周期 / scan:  与任务同周期；无内部记忆
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimTcColdJunctionErr
VAR_INPUT
    bEnable    : BOOL;
    fMeasC     : REAL;
    fCjActualC : REAL;
    fCjAssumeC : REAL;
    fSeebeckUv : REAL;
    fUvPerDeg  : REAL;
END_VAR
VAR_OUTPUT
    fOutC      : REAL;
    fErrC      : REAL;
    bCjFault   : BOOL;
    bTypeFault : BOOL;
    fSpanErrPct : REAL;
END_VAR
VAR
    fRatio : REAL;
    fDcj   : REAL;
END_VAR

fErrC := 0.0;
bCjFault := FALSE;
bTypeFault := FALSE;
fSpanErrPct := 0.0;

// 段 1｜直通
IF NOT bEnable THEN
    fOutC := fMeasC;
    RETURN;
END_IF;

// 段 2｜换算系数的除零防线：非正系数说明参数表损坏，按 K 型 41.0 兜底
IF fUvPerDeg <= 0.001 THEN
    fUvPerDeg := 41.0;
    bTypeFault := TRUE;
END_IF;
IF fSeebeckUv <= 0.001 THEN
    fSeebeckUv := 41.0;
END_IF;

// 段 3｜冷端偏差：平行偏移，与测点温度无关
fDcj := fCjActualC - fCjAssumeC;
fRatio := fSeebeckUv / fUvPerDeg;
fErrC := fDcj * fRatio;

// 段 4｜故障标记：2 ℃ 以上才报（避免正常波动误报）
bCjFault := (fDcj > 2.0) OR (fDcj < -2.0);
IF (fRatio > 1.02) OR (fRatio < 0.98) THEN
    bTypeFault := TRUE;
    // 分度号错的相对误差与绝对温度成正比：在 500 ℃ 处体现为 (ratio−1)×500
    fSpanErrPct := (fRatio - 1.0) * 100.0;
ELSE
    bTypeFault := FALSE;
    fSpanErrPct := 0.0;
END_IF;

fOutC := fMeasC + fErrC;
END_FUNCTION_BLOCK
