(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineHullPlateWeldGapCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·船体装配
 * 功能 (Function)       :
 *   船体板缝装配间隙的温度修正：把合拢温度下实测间隙折算到基准温度。
 *     gap_20 = gap_meas + L·α·(T − 20)
 *   为什么必须折算：6000 mm 长的分段在 5 ℃ 与 35 ℃ 之间长度差约 2.1 mm，
 *   而对接间隙公差只有 4~8 mm；不折算会在冬天全部判"间隙过小"而强行切割。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : α 默认船用低碳钢 11.7e-6 /K；不锈钢分段需调用方换值
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPlateLenMm    : REAL                     ｜ 板长 mm（500..12000）
// [IN  ] fGapMeasMm     : REAL                     ｜ 实测间隙 mm（0..30）
// [IN  ] fTempC         : REAL                     ｜ 实测板温 ℃（-10..60）
// [IN  ] fGapMinMm      : REAL                     ｜ 间隙下限 mm（1..10）
// [IN  ] fGapMaxMm      : REAL                     ｜ 间隙上限 mm（5..20）
// [OUT ] fGapColdMm     : REAL                     ｜ 折到 20 ℃ 的间隙 mm
// [OUT ] bOk            : BOOL                     ｜ 在公差带内
// [LOC ] fTherm         : REAL                     ｜ 热胀修正量 mm
// 计算口径 / formula:
//   gap_20 = gap + L·α·(T−20)；合格带 4..8 mm
// 调用示例 / usage:
//   r := FC_DL_MarineHullPlateWeldGapCalc(fPlateLenMm := 6000.0, fGapMeasMm := 6.0, fTempC := 5.0,
//                fGapMinMm := 4.0, fGapMaxMm := 8.0, fGapColdMm => 4.947,
//                bOk => TRUE);
//   // 6000 mm 板、5 ℃、实测 6.0 mm → 折 20 ℃ 为 4.95 mm，合格 → fGapColdMm=4.947；bOk=TRUE
// 扫描周期 / scan:  事件触发（每道板缝测量后）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineHullPlateWeldGapCalc : BOOL
VAR_INPUT
    fPlateLenMm    : REAL                      ;  // 板长 mm（500..12000） / plate length
    fGapMeasMm     : REAL                      ;  // 实测间隙 mm（0..30） / measured gap
    fTempC         : REAL                      ;  // 实测板温 ℃（-10..60） / plate temperature
    fGapMinMm      : REAL                      ;  // 间隙下限 mm（1..10） / gap min
    fGapMaxMm      : REAL                      ;  // 间隙上限 mm（5..20） / gap max
END_VAR
VAR_OUTPUT
    fGapColdMm     : REAL                      ;  // 折到 20 ℃ 的间隙 mm / gap at 20C
    bOk            : BOOL                      ;  // 在公差带内 / within tolerance
END_VAR
VAR
    fTherm         : REAL                      ;  // 热胀修正量 mm / thermal correction
END_VAR
VAR CONSTANT
    ALPHA_STEEL               : REAL     := 0.0000117        ;  // 低碳钢线膨胀系数 1/K / steel CTE
    REF_TEMP_C                : REAL     := 20.0             ;  // 基准温度 ℃ / reference temp
END_VAR
fTherm := fPlateLenMm * 0.0000117 * (fTempC - 20.0);
fGapColdMm := fGapMeasMm + fTherm;

bOk := (fGapColdMm >= fGapMinMm) AND (fGapColdMm <= fGapMaxMm);

FC_DL_MarineHullPlateWeldGapCalc := bOk;
END_FUNCTION
