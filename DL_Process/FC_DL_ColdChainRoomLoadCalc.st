(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainRoomLoadCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   冷库总冷负荷分项合成：围护传热（UA×内外温差）+ 货物热 + 门洞渗透 + 风机与
 *      照明。分项列出来是为了知道"该改哪一项"——围护占大头说明保温要加，渗透占大头
 *      说明门帘/风幕/开门管理要改，风机占比高则是蒸发器选型偏大在空转。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入围护 UA、内外温差、货物热、渗透热、风机热、库容；输出分项与总负荷、单位容积负荷
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fUaWK          : REAL                     ｜ 围护总 UA W/K
// [IN  ] fDeltaTK       : REAL                     ｜ 内外温差 K
// [IN  ] fProductKw     : REAL                     ｜ 货物热 kW
// [IN  ] fInfiltKw      : REAL                     ｜ 渗透热 kW
// [IN  ] fFanKw         : REAL                     ｜ 风机照明 kW
// [IN  ] fVolumeM3      : REAL                     ｜ 库容 m³
// [OUT ] fTransKw       : REAL                     ｜ 围护传热 kW
// [OUT ] fTotalKw       : REAL                     ｜ 总负荷 kW
// [OUT ] fWPerM3        : REAL                     ｜ 单位容积负荷 W/m³
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fSum           : REAL                     ｜ 分项累加
// 计算口径 / formula:
//   Q围护 = UA×ΔT/1000 kW；Q总 = Q围护+Q货+Q渗透+Q风机；W/m³ = Q总×1000/容积
// 调用示例 / usage:
//   r := FC_DL_ColdChainRoomLoadCalc(fUaWK := 900.0, fDeltaTK := 40.0, fProductKw := 12.0,
//                fInfiltKw := 6.0, fFanKw := 4.0, fVolumeM3 := 2000.0,
//                fTransKw => 36.0, fTotalKw => 58.0, fWPerM3 => 29.0,
//                bOk => TRUE);
//   // 围护 36 kW，总负荷 58 kW，单位容积 29 W/m³ → fTransKw=36.0；fTotalKw=58.0；fWPerM3=29.0；bOk=TRUE
// 扫描周期 / scan:  制冷系统选型或负荷复核时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainRoomLoadCalc : BOOL
VAR_INPUT
    fUaWK          : REAL                      ;  // 围护总 UA W/K / Envelope UA
    fDeltaTK       : REAL                      ;  // 内外温差 K / Delta T
    fProductKw     : REAL                      ;  // 货物热 kW / Product load
    fInfiltKw      : REAL                      ;  // 渗透热 kW / Infiltration
    fFanKw         : REAL                      ;  // 风机照明 kW / Fan and light
    fVolumeM3      : REAL                      ;  // 库容 m³ / Volume
END_VAR
VAR_OUTPUT
    fTransKw       : REAL                      ;  // 围护传热 kW / Transmission
    fTotalKw       : REAL                      ;  // 总负荷 kW / Total
    fWPerM3        : REAL                      ;  // 单位容积负荷 W/m³ / W per m3
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fSum           : REAL                      ;  // 分项累加 / Sum
END_VAR
VAR CONSTANT
    DL_CC_UA_MAX              : REAL     := 1.0E6            ;  // UA 上限 W/K / UA cap
    DL_CC_KW_MAX              : REAL     := 5000.0           ;  // 分项负荷上限 kW / Load cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainRoomLoadCalc := FALSE;
fTransKw := 0.0; fTotalKw := 0.0; fWPerM3 := 0.0; bOk := FALSE;

(* 段 1：域闸 *)
IF fVolumeM3 <= 0.0 THEN RETURN; END_IF;
IF (fUaWK <= 0.0) OR (fUaWK > DL_CC_UA_MAX) THEN RETURN; END_IF;
IF fDeltaTK <= 0.0 THEN RETURN; END_IF;
IF (fProductKw < 0.0) OR (fProductKw > DL_CC_KW_MAX) THEN RETURN; END_IF;
IF (fInfiltKw < 0.0) OR (fInfiltKw > DL_CC_KW_MAX) THEN RETURN; END_IF;
IF (fFanKw < 0.0) OR (fFanKw > DL_CC_KW_MAX) THEN RETURN; END_IF;

(* 段 2：围护传热 kW *)
fTransKw := fUaWK * fDeltaTK / 1000.0;

(* 段 3：分项累加 *)
fSum := fTransKw + fProductKw;
fSum := fSum + fInfiltKw;
fSum := fSum + fFanKw;
fTotalKw := fSum;

(* 段 4：单位容积负荷 *)
fWPerM3 := fTotalKw * 1000.0 / fVolumeM3;

bOk := TRUE;
FC_DL_ColdChainRoomLoadCalc := bOk;
END_FUNCTION
