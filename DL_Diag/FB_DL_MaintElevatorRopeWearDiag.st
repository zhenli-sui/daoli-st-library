(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintElevatorRopeWearDiag
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   电梯曳引钢丝绳磨损诊断。
 *   由实测绳径、标称绳径、断丝数与运行次数算出直径磨损率与断丝率，
 *   任一超限即给出更换建议。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 7588 曳引钢丝绳直径磨损与断丝数判定惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 实测绳径 0..30 mm；标称绳径 0..30 mm；断丝数 0..200；直径磨损上限 0..10 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rDiaNowMm         : REAL ｜ 实测绳径 mm
// [IN] rDiaNomMm         : REAL ｜ 标称绳径 mm
// [IN] iBrokenWires      : DINT ｜ 一个捻距内断丝数
// [IN] rDiaWearMaxPct    : REAL ｜ 直径磨损上限 %
// [IN] iWireMax          : DINT ｜ 断丝数上限
// [OUT] rDiaWearPct       : REAL ｜ 直径磨损率 %
// [OUT] bReplace          : BOOL ｜ 建议更换
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Wear=(Nom-Now)/Nom*100；Wear>上限 或 断丝>上限 → 更换
// 调用示例 / usage:
//   fbRope(bEn := TRUE, rDiaNowMm := 12.4, rDiaNomMm := 13.0, iBrokenWires := 6, rDiaWearMaxPct := 6.0, iWireMax := 10);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintElevatorRopeWearDiag
VAR_INPUT
    bEn            : BOOL   ; // 使能
    rDiaNowMm      : REAL   ; // 实测绳径 mm
    rDiaNomMm      : REAL   ; // 标称绳径 mm
    iBrokenWires   : DINT   ; // 一个捻距内断丝数
    rDiaWearMaxPct : REAL   ; // 直径磨损上限 %
    iWireMax       : DINT   ; // 断丝数上限

END_VAR
VAR_OUTPUT
    rDiaWearPct    : REAL   ; // 直径磨损率 %
    bReplace       : BOOL   ; // 建议更换
    bOk            : BOOL   ; // 参数合法

END_VAR
        bOk := FALSE;
        IF (rDiaNomMm <= 0.0) OR (rDiaNowMm <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rDiaNowMm > rDiaNomMm) THEN
            RETURN;
        END_IF;
        IF (iBrokenWires < 0) OR (iWireMax <= 0) THEN
            RETURN;
        END_IF;
        IF (rDiaWearMaxPct <= 0.0) OR (rDiaWearMaxPct > 10.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        rDiaWearPct := (rDiaNomMm - rDiaNowMm) / rDiaNomMm * 100.0;
        (* 直径磨损与断丝数任一超限即判更换 *)
        bReplace := (rDiaWearPct > rDiaWearMaxPct) OR (iBrokenWires > iWireMax);
END_FUNCTION_BLOCK
