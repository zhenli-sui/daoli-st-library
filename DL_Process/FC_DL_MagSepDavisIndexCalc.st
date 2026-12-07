(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MagSepDavisIndexCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   磁选可选性（Davis 管试验）指标：磁性物产率与铁回收率：
 *      磁性物产率 = 磁性物质量/试样质量；铁回收率 = 磁性物铁量/原样铁量。
 *      两者必须同时看：产率 24% 但回收率 56% 说明"该矿只有一半铁是磁性铁"，
 *      剩下一半在脉石或赤褐铁矿里，强磁/焙烧才拿得到——这直接决定选别流程要不要加段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 磁性物质量 g、试样质量 g、磁性物 TFe %、原样 TFe %
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMagMassG        : REAL                       ｜ Davis 管磁性物质量 g
// [IN  ] fTotalMassG      : REAL                       ｜ 试样总质量 g
// [IN  ] fMagFePct        : REAL                       ｜ 磁性物 TFe %
// [IN  ] fFeedFePct       : REAL                       ｜ 原样 TFe %
// [OUT ] fMagYieldPct     : REAL                       ｜ 磁性物产率 %
// [OUT ] fFeRecoveryPct   : REAL                       ｜ 铁回收率 %
// [OUT ] fNonMagFeShare   : REAL                       ｜ 非磁性铁占比 0~1
// [OUT ] bLowRecovery     : BOOL                       ｜ 回收率<70%（需补选别段）
// 计算口径 / formula: γ=Mmag/Mtot；RFe=Mmag·βmag/(Mtot·βfeed)
// 调用示例 / usage:
//   bOk := FC_DL_MagSepDavisIndexCalc(fMagMassG := 12.0, fTotalMassG := 50.0,
//           fMagFePct := 65.0, fFeedFePct := 28.0, fMagYieldPct => fY,
//           fFeRecoveryPct => fR, fNonMagFeShare => fN);
//   // 期望输出: fY=24.0 fR=55.71 fN=0.4429
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MagSepDavisIndexCalc : BOOL
VAR_INPUT
    fMagMassG        : REAL                      ;  // Davis 管磁性物质量 g / Magnetic fraction mass
    fTotalMassG      : REAL                      ;  // 试样总质量 g / Sample mass
    fMagFePct        : REAL                      ;  // 磁性物 TFe % / Magnetic fraction TFe
    fFeedFePct       : REAL                      ;  // 原样 TFe % / Head sample TFe
END_VAR
VAR_OUTPUT
    fMagYieldPct     : REAL                      ;  // 磁性物产率 % / Magnetic yield
    fFeRecoveryPct   : REAL                      ;  // 铁回收率 % / Iron recovery
    fNonMagFeShare   : REAL                      ;  // 非磁性铁占比 0~1 / Non-magnetic iron share
    bLowRecovery     : BOOL                      ;  // 回收率<70%（需补选别段） / Low recovery
END_VAR

IF (fTotalMassG <= 0.0) OR (fFeedFePct <= 0.0) OR (fMagMassG > fTotalMassG) THEN
    fMagYieldPct := 0.0; fFeRecoveryPct := 0.0; fNonMagFeShare := 1.0;
    bLowRecovery := TRUE;
    FC_DL_MagSepDavisIndexCalc := FALSE;
    RETURN;
END_IF;

fMagYieldPct  := fMagMassG / fTotalMassG * 100.0;
fFeRecoveryPct := (fMagMassG * fMagFePct) / (fTotalMassG * fFeedFePct) * 100.0;
fNonMagFeShare := 1.0 - fFeRecoveryPct / 100.0;
IF fNonMagFeShare < 0.0 THEN fNonMagFeShare := 0.0; END_IF;

bLowRecovery := fFeRecoveryPct < 70.0;

FC_DL_MagSepDavisIndexCalc := bLowRecovery = FALSE;

END_FUNCTION
