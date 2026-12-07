(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundryPourTempLoss
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   浇包等待期的温降核算（包壁等效 UA 折算法）：Q = UA×(T−环境)×t，再按铁水热容
 *      折成温降。用于判断"这一包还能不能浇"以及是否需要加盖/回炉。等待时间是被低估
 *      的变量：造型线堵 5 min，包口敞开的下层铁水就能掉 50 K 以上，薄壁件最先出冷隔。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入铁水温度、环境温度、等待时长、铁水质量、包壁等效 UA；输出温降与出包温度
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTempC         : REAL                     ｜ 出包温度 °C
// [IN  ] fAmbC          : REAL                     ｜ 环境温度 °C
// [IN  ] fWaitS         : REAL                     ｜ 等待时长 s
// [IN  ] fMassKg        : REAL                     ｜ 铁水质量 kg
// [IN  ] fUaWK          : REAL                     ｜ 包壁等效 UA W/K
// [IN  ] fTempMinC      : REAL                     ｜ 允许最低浇注温度 °C
// [OUT ] fLossK         : REAL                     ｜ 温降 K
// [OUT ] fTempOut       : REAL                     ｜ 预计浇注温度 °C
// [OUT ] bBelowMin      : BOOL                     ｜ 低于允许温度
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fHeatJ         : REAL                     ｜ 散热 J
// 计算口径 / formula:
//   Q = UA×(T−Tamb)×t；ΔT = Q/(m×0.75×1000)；出包温度 = T − ΔT；低于下限判风险
// 调用示例 / usage:
//   r := FC_DL_FoundryPourTempLoss(fTempC := 1450.0, fAmbC := 30.0, fWaitS := 300.0,
//                fMassKg := 500.0, fUaWK := 45.0, fTempMinC := 1380.0,
//                fLossK => 51.12, fTempOut => 1398.88, bBelowMin => FALSE,
//                bOk => TRUE);
//   // 等待 300 s 散热 19.17 MJ，温降 51.1 K，预计 1398.9 °C 仍在 1380 °C 以上 → fLossK=51.12；fTempOut=1398.88；bBelowMin=FALSE；bOk=TRUE
// 扫描周期 / scan:  每次出包至浇注的等待期内按 10 s 周期累加调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundryPourTempLoss : BOOL
VAR_INPUT
    fTempC         : REAL                      ;  // 出包温度 °C / Ladle temp
    fAmbC          : REAL                      ;  // 环境温度 °C / Ambient
    fWaitS         : REAL                      ;  // 等待时长 s / Wait seconds
    fMassKg        : REAL                      ;  // 铁水质量 kg / Mass
    fUaWK          : REAL                      ;  // 包壁等效 UA W/K / Ladle UA
    fTempMinC      : REAL                      ;  // 允许最低浇注温度 °C / Min pour temp
END_VAR
VAR_OUTPUT
    fLossK         : REAL                      ;  // 温降 K / Loss K
    fTempOut       : REAL                      ;  // 预计浇注温度 °C / Pour temp
    bBelowMin      : BOOL                      ;  // 低于允许温度 / Below min
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fHeatJ         : REAL                      ;  // 散热 J / Heat loss
END_VAR
VAR CONSTANT
    DL_FD_CP_J                : REAL     := 750.0            ;  // 铁水比热 J/(kg·K) / Cp J
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundryPourTempLoss := FALSE;
fLossK := 0.0; fTempOut := 0.0; bBelowMin := FALSE; bOk := FALSE;

(* 段 1：域闸（质量/UA/时间必须为正，否则除零或负温降） *)
IF fMassKg <= 0.0 THEN RETURN; END_IF;
IF fWaitS <= 0.0 THEN RETURN; END_IF;
IF fUaWK <= 0.0 THEN RETURN; END_IF;
IF fTempC <= fAmbC THEN RETURN; END_IF;

(* 段 2：散热与温降 *)
fHeatJ := fUaWK * (fTempC - fAmbC) * fWaitS;
fLossK := fHeatJ / (fMassKg * DL_FD_CP_J);

(* 段 3：出包温度（钳到环境温度以上，防止大等待时算出负温） *)
fTempOut := fTempC - fLossK;
IF fTempOut < fAmbC THEN fTempOut := fAmbC; END_IF;

bBelowMin := fTempOut < fTempMinC;
bOk := TRUE;
FC_DL_FoundryPourTempLoss := bBelowMin;
END_FUNCTION
