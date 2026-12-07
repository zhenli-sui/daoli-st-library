(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperSizePressPickupCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   膜式施胶压榨（film size press）拾取量与施胶液消耗：
 *      施胶量 gsm = 原纸定量 × 拾取率；液耗 L/h 由绝干施胶量除以固含量与密度得到。
 *      为什么不能只报拾取率：现场调施胶辊速比的依据是"每小时要配多少胶液"，
 *      拾取率是质量口径，液耗是配料口径，两者相差一个固含与密度，混淆会导致配液罐抽空或溢流。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 定量 g/m²、速度 m/min、幅宽 m、固含 %、密度 kg/L；拾取率按绝干计
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBaseGsm       : REAL                       ｜ 原纸定量 g/m²
// [IN  ] fPickupPct     : REAL                       ｜ 拾取率 %（绝干）
// [IN  ] fSpeedMpm      : REAL                       ｜ 纸机车速 m/min
// [IN  ] fWidthM        : REAL                       ｜ 成纸幅宽 m
// [IN  ] fSolidsPct     : REAL                       ｜ 施胶液固含量 %
// [IN  ] fDensityKgL    : REAL                       ｜ 施胶液密度 kg/L
// [OUT ] fSizeGsm       : REAL                       ｜ 施胶量 g/m²
// [OUT ] fSolutionLph   : REAL                       ｜ 施胶液消耗 L/h
// [OUT ] bOverload      : BOOL                       ｜ 拾取率超 18%（膜转移上限）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fAreaM2h       : REAL                       ｜ 小时产量面积 m²/h
// [LOC ] fDryKgH        : REAL                       ｜ 绝干施胶量 kg/h
// 计算口径 / formula: gsm_size = gsm_base·P/100；m_dry = gsm_size·(W·v·60)/1000；V = m_dry/(S/100)/rho
// 调用示例 / usage:
//   bV := FC_DL_PaperSizePressPickupCalc(fBaseGsm := 80.0, fPickupPct := 4.0, fSpeedMpm := 900.0,
//                 fWidthM := 4.0, fSolidsPct := 12.0, fDensityKgL := 1.02,
//                 fSizeGsm => fG, fSolutionLph => fL, bOverload => bOv, bOk => bOk);
//         // 3.2 g/m²；面积 216000 m²/h；绝干 691.2 kg/h；液耗 ≈ 5647 L/h
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperSizePressPickupCalc : BOOL
VAR_INPUT
    fBaseGsm       : REAL                      ;  // 原纸定量 g/m² / Base paper grammage
    fPickupPct     : REAL                      ;  // 拾取率 %（绝干） / Pickup ratio on oven-dry basis
    fSpeedMpm      : REAL                      ;  // 纸机车速 m/min / Machine speed
    fWidthM        : REAL                      ;  // 成纸幅宽 m / Deckle width
    fSolidsPct     : REAL                      ;  // 施胶液固含量 % / Size solution solids content
    fDensityKgL    : REAL                      ;  // 施胶液密度 kg/L / Size solution density
END_VAR
VAR_OUTPUT
    fSizeGsm       : REAL                      ;  // 施胶量 g/m² / Size add-on grammage
    fSolutionLph   : REAL                      ;  // 施胶液消耗 L/h / Size solution consumption
    bOverload      : BOOL                      ;  // 拾取率超 18%（膜转移上限） / Pickup above the film-transfer limit
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fAreaM2h       : REAL                      ;  // 小时产量面积 m²/h / Coated area per hour
    fDryKgH        : REAL                      ;  // 绝干施胶量 kg/h / Oven-dry size mass flow
END_VAR
VAR CONSTANT
    DL_SP_PICKUP_MAX     : REAL       := 18.0          ;  // 膜式施胶拾取上限 % / Film size press pickup limit
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperSizePressPickupCalc := FALSE;
bOk := FALSE; bOverload := FALSE;
fSizeGsm := 0.0; fSolutionLph := 0.0;

(* 段 1：全域闸 *)
IF (fBaseGsm < 25.0) OR (fBaseGsm > 400.0) THEN RETURN; END_IF;      // 定量越界 / Grammage out of range
IF (fPickupPct < 0.0) OR (fPickupPct > 30.0) THEN RETURN; END_IF;    // 拾取率越界 / Pickup out of range
IF (fSpeedMpm < 50.0) OR (fSpeedMpm > 2000.0) THEN RETURN; END_IF;   // 车速越界 / Speed out of range
IF (fWidthM < 0.5) OR (fWidthM > 12.0) THEN RETURN; END_IF;          // 幅宽越界 / Width out of range
IF (fSolidsPct < 2.0) OR (fSolidsPct > 40.0) THEN RETURN; END_IF;    // 固含越界 / Solids out of range
IF (fDensityKgL < 0.90) OR (fDensityKgL > 1.40) THEN RETURN; END_IF; // 密度越界 / Density out of range

(* 段 2：面积与绝干量 *)
fSizeGsm := fBaseGsm * fPickupPct / 100.0;                 // 施胶量 g/m² / Size add-on
fAreaM2h := fWidthM * fSpeedMpm * 60.0;                    // m²/h / Area per hour
fDryKgH  := fSizeGsm * fAreaM2h / 1000.0;                  // g/h → kg/h / Dry mass flow

(* 段 3：液耗（绝干 ÷ 固含 ÷ 密度） *)
IF fDryKgH > 0.0 THEN
    fSolutionLph := fDryKgH / (fSolidsPct / 100.0) / fDensityKgL;
END_IF;

bOverload := fPickupPct > DL_SP_PICKUP_MAX;                // 超膜转移上限 / Above film-transfer limit
bOk := TRUE;
FC_DL_PaperSizePressPickupCalc := bOk;

END_FUNCTION
