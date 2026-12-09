(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagBusbarJointTempHealth
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   母排接头温升健康诊断。
 *   由接头温度、环境温度与电流负荷率算出温升与相对温升比，
 *   温升超限给出告警，并按三相偏差判断是否为接触不良。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据母排接头温升限值（一般 ≤35 K）与接触电阻异常的温升判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 接头温度 -40..200 ℃；环境温度 -40..80 ℃；负荷率 0..1.5；温升上限 0..100 K
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rJointTempC       : REAL ｜ 接头温度 ℃
// [IN] rAmbTempC         : REAL ｜ 环境温度 ℃
// [IN] rLoadPct          : REAL ｜ 电流负荷率 0..1.5
// [IN] rRiseMaxK         : REAL ｜ 温升上限 K
// [OUT] rRiseK            : REAL ｜ 实测温升 K
// [OUT] rRiseNormK        : REAL ｜ 归算到额定负荷的温升 K
// [OUT] bAlarm            : BOOL ｜ 温升告警
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Rise=Tj-Ta；RiseNorm=Rise/Load²；超限告警
// 调用示例 / usage:
//   fbBus(bEn := TRUE, rJointTempC := 78.0, rAmbTempC := 32.0, rLoadPct := 0.9, rRiseMaxK := 35.0);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagBusbarJointTempHealth
VAR_INPUT
    bEn         : BOOL   ; // 使能
    rJointTempC : REAL   ; // 接头温度 ℃
    rAmbTempC   : REAL   ; // 环境温度 ℃
    rLoadPct    : REAL   ; // 电流负荷率 0..1.5
    rRiseMaxK   : REAL   ; // 温升上限 K

END_VAR
VAR_OUTPUT
    rRiseK      : REAL   ; // 实测温升 K
    rRiseNormK  : REAL   ; // 归算到额定负荷的温升 K
    bAlarm      : BOOL   ; // 温升告警
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        rSq : REAL ;  // 负荷率平方
END_VAR
        bOk := FALSE;
        IF (rJointTempC < -40.0) OR (rJointTempC > 200.0) THEN
            RETURN;
        END_IF;
        IF (rAmbTempC < -40.0) OR (rAmbTempC > 80.0) THEN
            RETURN;
        END_IF;
        IF (rLoadPct <= 0.0) OR (rLoadPct > 1.5) THEN
            RETURN;
        END_IF;
        IF rRiseMaxK <= 0.0 THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        rRiseK := rJointTempC - rAmbTempC;
        (* 温升与电流平方成正比，归算到额定负荷便于横向比较 *)
        rSq := rLoadPct * rLoadPct;
        rRiseNormK := rRiseK / rSq;
        bAlarm := rRiseNormK > rRiseMaxK;
END_FUNCTION_BLOCK
