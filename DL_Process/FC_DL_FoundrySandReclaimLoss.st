(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundrySandReclaimLoss
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   旧砂再生烧损率：再生投入与产出之差除以投入，直接等于需要补充的新砂量（t/h）。
 *      烧损率上升的物理原因是砂粒表面的死黏土与碳膜被反复热冲击后粉化，被除尘抽走；
 *      它同时意味着砂铁比在偷偷变高、新砂采购与废砂处置成本双涨，是型砂系统的
 *      早期健康指标而不是财务指标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入再生投入/产出（t/h）与烧损上限；输出烧损率与新砂补充需求
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fInTph         : REAL                     ｜ 再生投入 t/h
// [IN  ] fOutTph        : REAL                     ｜ 再生产出 t/h
// [IN  ] fLossLimitPct  : REAL                     ｜ 烧损率上限 %
// [OUT ] fLossPct       : REAL                     ｜ 烧损率 %
// [OUT ] fNewSandTph    : REAL                     ｜ 新砂补充 t/h
// [OUT ] bOverLimit     : BOOL                     ｜ 超上限
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fDiff          : REAL                     ｜ 差值中间量
// 计算口径 / formula:
//   烧损率 = (投入 − 产出)/投入 × 100 %；新砂 t/h = 投入 − 产出；超上限判异常
// 调用示例 / usage:
//   r := FC_DL_FoundrySandReclaimLoss(fInTph := 50.0, fOutTph := 45.5, fLossLimitPct := 8.0,
//                fLossPct => 9.0, fNewSandTph => 4.5, bOverLimit => TRUE,
//                bOk => TRUE);
//   // 烧损 9.0 %、需补新砂 4.5 t/h，超 8 % 上限判异常 → fLossPct=9.0；fNewSandTph=4.5；bOverLimit=TRUE；bOk=TRUE
// 扫描周期 / scan:  每班再生线盘点时调用一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundrySandReclaimLoss : BOOL
VAR_INPUT
    fInTph         : REAL                      ;  // 再生投入 t/h / In tph
    fOutTph        : REAL                      ;  // 再生产出 t/h / Out tph
    fLossLimitPct  : REAL                      ;  // 烧损率上限 % / Loss limit
END_VAR
VAR_OUTPUT
    fLossPct       : REAL                      ;  // 烧损率 % / Loss percent
    fNewSandTph    : REAL                      ;  // 新砂补充 t/h / New sand tph
    bOverLimit     : BOOL                      ;  // 超上限 / Over limit
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fDiff          : REAL                      ;  // 差值中间量 / Diff
END_VAR
VAR CONSTANT
    DL_FD_LOSS_MAX            : REAL     := 60.0             ;  // 烧损率物理上限 % / Loss cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundrySandReclaimLoss := FALSE;
fLossPct := 0.0; fNewSandTph := 0.0; bOverLimit := FALSE; bOk := FALSE;

(* 段 1：域闸（投入为 0 → 除零；产出大于投入 → 计量错） *)
IF fInTph <= 0.0 THEN RETURN; END_IF;
IF fOutTph < 0.0 THEN RETURN; END_IF;
IF fOutTph > fInTph THEN RETURN; END_IF;
IF fLossLimitPct <= 0.0 THEN RETURN; END_IF;

(* 段 2：烧损率与补充量 *)
fDiff := fInTph - fOutTph;
fLossPct := fDiff / fInTph * 100.0;
fNewSandTph := fDiff;

(* 段 3：上限判定（物理上限 60 % 之外视为计量异常） *)
IF fLossPct <= DL_FD_LOSS_MAX THEN
    bOverLimit := fLossPct > fLossLimitPct;
END_IF;

bOk := TRUE;
FC_DL_FoundrySandReclaimLoss := bOverLimit;
END_FUNCTION
