(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperSmelterMatteGradeCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   闪速炉冰铜品位核算。
 *   由精矿投料量、铜品位与铜入冰铜回收率反算冰铜含铜百分比，
 *   供转炉吹炼周期与炉温制度调整参考。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据铜冶炼物料平衡与冰铜品位（Cu 50~70 %）的常规工艺核算
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 精矿量 0..500 t/h；铜品位 0..60 %；回收率 0..100 %；冰铜量 >0 t/h
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rConcTph          : REAL ｜ 精矿投料量 t/h
// [IN] rCuGradePct       : REAL ｜ 精矿铜品位 %
// [IN] rCuRecoveryPct    : REAL ｜ 铜入冰铜回收率 %
// [IN] rMatteTph         : REAL ｜ 冰铜产出量 t/h
// [OUT] rMatteCuPct       : REAL ｜ 冰铜铜品位 %
// [OUT] rCuInMatteTph     : REAL ｜ 入冰铜铜量 t/h
// [OUT] bLowGrade         : BOOL ｜ 品位低于下限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Cu_in=Conc*Cu%*Rec%；MatteCu%=Cu_in/Matte*100
// 调用示例 / usage:
//   rPct := FC_DL_CopperSmelterMatteGradeCalc(120.0, 25.0, 97.0, 48.0, rMatte, rCu, bLow, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CopperSmelterMatteGradeCalc : REAL
VAR_INPUT
    rConcTph       : REAL   ; // 精矿投料量 t/h
    rCuGradePct    : REAL   ; // 精矿铜品位 %
    rCuRecoveryPct : REAL   ; // 铜入冰铜回收率 %
    rMatteTph      : REAL   ; // 冰铜产出量 t/h

END_VAR
VAR_OUTPUT
    rMatteCuPct    : REAL   ; // 冰铜铜品位 %
    rCuInMatteTph  : REAL   ; // 入冰铜铜量 t/h
    bLowGrade      : BOOL   ; // 品位低于下限
    bOk            : BOOL   ; // 参数合法

END_VAR
VAR
        rCuIn : REAL ;  // 入冰铜铜量 t/h
END_VAR
        rMatteCuPct := 0.0;
        rCuInMatteTph := 0.0;
        bLowGrade := FALSE;
        bOk := FALSE;
        (* 冰铜量为零时无法求品位，直接返回避免除零 *)
        IF (rConcTph <= 0.0) OR (rMatteTph <= 0.0) THEN
            RETURN;
        END_IF;
        (* 品位与回收率必须在物理区间内 *)
        IF (rCuGradePct <= 0.0) OR (rCuGradePct > 100.0) THEN
            RETURN;
        END_IF;
        IF (rCuRecoveryPct < 0.0) OR (rCuRecoveryPct > 100.0) THEN
            RETURN;
        END_IF;
        (* 铜量先折成吨每小时，再折算冰铜品位 *)
        rCuIn := rConcTph * rCuGradePct / 100.0 * rCuRecoveryPct / 100.0;
        rCuInMatteTph := rCuIn;
        rMatteCuPct := rCuIn / rMatteTph * 100.0;
        (* 低于 45 % 视为品位偏低，需要补热或调矿 *)
        bLowGrade := rMatteCuPct < 45.0;
        bOk := TRUE;
        FC_DL_CopperSmelterMatteGradeCalc := rMatteCuPct;
END_FUNCTION
