(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperFlueDustRecycleCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   冶炼烟尘铜回收与配料修正。
 *   由烟尘量、含铜品位与返回配料比例，算出返回铜量与精矿配比修正量，
 *   避免烟尘堆存造成铜损失与环保压力。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据烟尘返回配料（返料率 60~90 %）的冶炼厂通用物料平衡做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 烟尘量 0..100 t/d；烟尘含铜 0..30 %；返回率 0..100 %；精矿铜品位 0..60 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rDustTpd          : REAL ｜ 烟尘量 t/d
// [IN] rDustCuPct        : REAL ｜ 烟尘含铜 %
// [IN] rReturnPct        : REAL ｜ 返回配料比例 %
// [IN] rConcCuPct        : REAL ｜ 精矿铜品位 %
// [OUT] rReturnCuTpd      : REAL ｜ 返回铜量 t/d
// [OUT] rConcReplaceTpd   : REAL ｜ 精矿替代量 t/d
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: CuRet=Dust*Cu%*Ret%；ConcReplace=CuRet/(ConcCu%)
// 调用示例 / usage:
//   rCu := FC_DL_CopperFlueDustRecycleCalc(12.0, 18.0, 80.0, 25.0, rRet, rRep, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CopperFlueDustRecycleCalc : REAL
VAR_INPUT
    rDustTpd        : REAL   ; // 烟尘量 t/d
    rDustCuPct      : REAL   ; // 烟尘含铜 %
    rReturnPct      : REAL   ; // 返回配料比例 %
    rConcCuPct      : REAL   ; // 精矿铜品位 %

END_VAR
VAR_OUTPUT
    rReturnCuTpd    : REAL   ; // 返回铜量 t/d
    rConcReplaceTpd : REAL   ; // 精矿替代量 t/d
    bOk             : BOOL   ; // 参数合法

END_VAR
VAR
        rCuRet : REAL ;  // 返回铜量 t/d
END_VAR
        rReturnCuTpd := 0.0;
        rConcReplaceTpd := 0.0;
        bOk := FALSE;
        (* 精矿品位为零时替代量无意义 *)
        IF (rConcCuPct <= 0.0) OR (rDustTpd <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rReturnPct < 0.0) OR (rReturnPct > 100.0) THEN
            RETURN;
        END_IF;
        IF (rDustCuPct < 0.0) OR (rDustCuPct > 100.0) THEN
            RETURN;
        END_IF;
        (* 返回铜量按烟尘量、品位、返回率三连乘 *)
        rCuRet := rDustTpd * rDustCuPct / 100.0 * rReturnPct / 100.0;
        rReturnCuTpd := rCuRet;
        (* 折算成可替代的精矿吨数，保持铜量守恒 *)
        rConcReplaceTpd := rCuRet / (rConcCuPct / 100.0);
        bOk := TRUE;
        FC_DL_CopperFlueDustRecycleCalc := rCuRet;
END_FUNCTION
