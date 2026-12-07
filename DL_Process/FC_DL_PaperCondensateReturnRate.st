(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCondensateReturnRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   烘缸冷凝水回收率与闪蒸率：
 *      回收率 = 回水量/供汽量；闪蒸率 x = cp·(T_trap − T_flash)/h_fg，闪蒸量 = 回水量 × x。
 *      为什么要算闪蒸：冷凝水到常压闪蒸罐会自蒸发 8%~12%，这部分蒸汽可回收进低压网，
 *      不回算就会把"回收率 85%"当成热回收 85%，实际热回收只有 70% 出头。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 流量 kg/h、温度 ℃、汽化潜热 kJ/kg；cp 取 4.19 kJ/(kg·K)
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSteamKgH      : REAL                       ｜ 供汽量 kg/h
// [IN  ] fReturnKgH     : REAL                       ｜ 冷凝水回水量 kg/h
// [IN  ] fTrapC         : REAL                       ｜ 疏水阀出口温度 ℃
// [IN  ] fFlashC        : REAL                       ｜ 闪蒸罐压力对应饱和温度 ℃
// [IN  ] fHfg           : REAL                       ｜ 该压力下汽化潜热 kJ/kg
// [OUT ] fReturnPct     : REAL                       ｜ 回收率 %
// [OUT ] fFlashPct      : REAL                       ｜ 闪蒸率 %
// [OUT ] fFlashKgH      : REAL                       ｜ 闪蒸蒸汽量 kg/h
// [OUT ] fLossPct       : REAL                       ｜ 未回收率 %
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fDt            : REAL                       ｜ 疏水至闪蒸温差 K
// [LOC ] fX             : REAL                       ｜ 闪蒸质量分数
// 计算口径 / formula: η_r=m_r/m_s·100；x=cp·ΔT/h_fg；m_flash=m_r·x
// 调用示例 / usage:
//   bV := FC_DL_PaperCondensateReturnRate(fSteamKgH := 10000.0, fReturnKgH := 8500.0,
//                 fTrapC := 158.0, fFlashC := 100.0, fHfg := 2257.0,
//                 fReturnPct => fR, fFlashPct => fX, fFlashKgH => fF, fLossPct => fL, bOk => bOk);
//         // 85%；闪蒸率 10.8%；闪蒸量 915 kg/h；热损失 15%
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCondensateReturnRate : BOOL
VAR_INPUT
    fSteamKgH      : REAL                      ;  // 供汽量 kg/h / Steam supply
    fReturnKgH     : REAL                      ;  // 冷凝水回水量 kg/h / Condensate returned
    fTrapC         : REAL                      ;  // 疏水阀出口温度 ℃ / Trap outlet temperature
    fFlashC        : REAL                      ;  // 闪蒸罐压力对应饱和温度 ℃ / Flash vessel saturation temperature
    fHfg           : REAL                      ;  // 该压力下汽化潜热 kJ/kg / Latent heat at flash pressure
END_VAR
VAR_OUTPUT
    fReturnPct     : REAL                      ;  // 回收率 % / Condensate return ratio
    fFlashPct      : REAL                      ;  // 闪蒸率 % / Flash steam fraction
    fFlashKgH      : REAL                      ;  // 闪蒸蒸汽量 kg/h / Flash steam mass flow
    fLossPct       : REAL                      ;  // 未回收率 % / Unreturned fraction
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fDt            : REAL                      ;  // 疏水至闪蒸温差 K / Temperature drop
    fX             : REAL                      ;  // 闪蒸质量分数 / Flash mass fraction
END_VAR
VAR CONSTANT
    DL_CP_WATER          : REAL       := 4.19          ;  // 水比热 kJ/(kg·K) / Water specific heat
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperCondensateReturnRate := FALSE;
bOk := FALSE;
fReturnPct := 0.0; fFlashPct := 0.0; fFlashKgH := 0.0; fLossPct := 0.0;

(* 段 1：全域闸 *)
IF (fSteamKgH < 100.0) OR (fSteamKgH > 200000.0) THEN RETURN; END_IF;  // 供汽量越界 / Supply out of range
IF (fReturnKgH < 0.0) OR (fReturnKgH > fSteamKgH) THEN RETURN; END_IF;  // 回水量非法 / Return out of range
IF (fTrapC < 60.0) OR (fTrapC > 250.0) THEN RETURN; END_IF;            // 温度越界 / Temperature out of range
IF (fFlashC < 40.0) OR (fFlashC >= fTrapC) THEN RETURN; END_IF;        // 闪蒸温度必须低于疏水温度 / Flash below trap
IF (fHfg < 1800.0) OR (fHfg > 2500.0) THEN RETURN; END_IF;             // 潜热越界 / Latent heat out of range

(* 段 2：回收率与闪蒸 *)
IF fSteamKgH > 0.0 THEN
    fReturnPct := fReturnKgH / fSteamKgH * 100.0;
END_IF;
fDt := fTrapC - fFlashC;
fX := DL_CP_WATER * fDt / fHfg;
IF fX > 0.30 THEN fX := 0.30; END_IF;                                  // 上限钳位（防超临界假值）/ Clamp
fFlashPct := fX * 100.0;
fFlashKgH := fReturnKgH * fX;
fLossPct := 100.0 - fReturnPct;

bOk := TRUE;
FC_DL_PaperCondensateReturnRate := bOk;

END_FUNCTION
