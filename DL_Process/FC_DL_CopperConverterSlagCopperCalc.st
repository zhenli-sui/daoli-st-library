(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperConverterSlagCopperCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   转炉吹炼渣含铜核算。
 *   由入炉冰铜铜量、吹炼回收率与渣量，反算渣中铜损失率与渣含铜百分比，
 *   用于判断渣选矿回收的必要性。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据转炉吹炼铜损失主要进入炉渣的物料平衡关系
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 冰铜铜量 0..200 t；吹炼回收率 0..100 %；渣量 0..200 t；渣含铜上限 0..5 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rCuInTon          : REAL ｜ 入炉冰铜含铜量 t
// [IN] rBlowRecoveryPct  : REAL ｜ 吹炼铜回收率 %
// [IN] rSlagTon          : REAL ｜ 炉渣产出量 t
// [IN] rSlagLimitPct     : REAL ｜ 渣含铜上限 %
// [OUT] rSlagCuPct        : REAL ｜ 渣含铜 %
// [OUT] rCuLossTon        : REAL ｜ 铜损失量 t
// [OUT] bOver             : BOOL ｜ 超上限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Loss=CuIn*(1-Rec%)；SlagCu%=Loss/Slag*100
// 调用示例 / usage:
//   rPct := FC_DL_CopperConverterSlagCopperCalc(60.0, 98.5, 30.0, 1.0, rSlag, rLoss, bOver, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CopperConverterSlagCopperCalc : REAL
VAR_INPUT
    rCuInTon         : REAL   ; // 入炉冰铜含铜量 t
    rBlowRecoveryPct : REAL   ; // 吹炼铜回收率 %
    rSlagTon         : REAL   ; // 炉渣产出量 t
    rSlagLimitPct    : REAL   ; // 渣含铜上限 %

END_VAR
VAR_OUTPUT
    rSlagCuPct       : REAL   ; // 渣含铜 %
    rCuLossTon       : REAL   ; // 铜损失量 t
    bOver            : BOOL   ; // 超上限
    bOk              : BOOL   ; // 参数合法

END_VAR
VAR
        rLoss : REAL ;  // 铜损失量 t
END_VAR
        rSlagCuPct := 0.0;
        rCuLossTon := 0.0;
        bOver := FALSE;
        bOk := FALSE;
        (* 渣量为零时无法折算百分比 *)
        IF (rSlagTon <= 0.0) OR (rCuInTon <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rBlowRecoveryPct < 0.0) OR (rBlowRecoveryPct > 100.0) THEN
            RETURN;
        END_IF;
        (* 损失铜量 = 入炉铜量 ×（1 - 回收率）*)
        rLoss := rCuInTon * (100.0 - rBlowRecoveryPct) / 100.0;
        rCuLossTon := rLoss;
        rSlagCuPct := rLoss / rSlagTon * 100.0;
        bOver := rSlagCuPct > rSlagLimitPct;
        bOk := TRUE;
        FC_DL_CopperConverterSlagCopperCalc := rSlagCuPct;
END_FUNCTION
