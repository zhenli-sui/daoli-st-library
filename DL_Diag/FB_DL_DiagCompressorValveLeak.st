(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagCompressorValveLeak
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   往复式压缩机阀片泄漏诊断。
 *   由排气压力、吸气压力与排气温度偏离度估算阀片泄漏指数，
 *   超限时给出泄漏告警并按严重度分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据往复压缩机阀片泄漏时排气温度升高、容积流量下降的现场判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 排气压力 0..10 MPa；吸气压力 0..2 MPa；排气温度 0..250 ℃；基准温度 0..250 ℃
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rDischMpa         : REAL ｜ 排气压力 MPa
// [IN] rSuctMpa          : REAL ｜ 吸气压力 MPa
// [IN] rDischTempC       : REAL ｜ 排气温度 ℃
// [IN] rBaseTempC        : REAL ｜ 基准排气温度 ℃
// [IN] rWarnIdx          : REAL ｜ 告警指数阈值
// [OUT] rLeakIdx          : REAL ｜ 泄漏指数
// [OUT] iSeverity         : DINT ｜ 严重度 0=正常 1=轻微 2=严重
// [OUT] bAlarm            : BOOL ｜ 泄漏告警
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Idx=(T-Tb)/Tb*100 + (1-(Pd-Ps)/PdNom)*50
// 调用示例 / usage:
//   fbValve(bEn := TRUE, rDischMpa := 2.4, rSuctMpa := 0.3, rDischTempC := 142.0, rBaseTempC := 120.0, rWarnIdx := 15.0);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagCompressorValveLeak
VAR_INPUT
    bEn         : BOOL   ; // 使能
    rDischMpa   : REAL   ; // 排气压力 MPa
    rSuctMpa    : REAL   ; // 吸气压力 MPa
    rDischTempC : REAL   ; // 排气温度 ℃
    rBaseTempC  : REAL   ; // 基准排气温度 ℃
    rWarnIdx    : REAL   ; // 告警指数阈值

END_VAR
VAR_OUTPUT
    rLeakIdx    : REAL   ; // 泄漏指数
    iSeverity   : DINT   ; // 严重度 0=正常 1=轻微 2=严重
    bAlarm      : BOOL   ; // 泄漏告警
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        rTempDev : REAL ;  // 温度偏离百分比
        rRatio : REAL ;   // 压比
END_VAR
        bOk := FALSE;
        IF (rDischMpa <= 0.0) OR (rSuctMpa < 0.0) THEN
            RETURN;
        END_IF;
        IF (rBaseTempC <= 0.0) OR (rDischTempC < 0.0) THEN
            RETURN;
        END_IF;
        IF rDischMpa <= rSuctMpa THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        rTempDev := (rDischTempC - rBaseTempC) / rBaseTempC * 100.0;
        rRatio := (rDischMpa - rSuctMpa) / rDischMpa;
        (* 压比下降折算成附加指数，权重 50 *)
        rLeakIdx := rTempDev + (1.0 - rRatio) * 50.0;
        IF rLeakIdx >= rWarnIdx * 2.0 THEN
            iSeverity := 2;
            bAlarm := TRUE;
        ELSIF rLeakIdx >= rWarnIdx THEN
            iSeverity := 1;
            bAlarm := TRUE;
        ELSE
            iSeverity := 0;
            bAlarm := FALSE;
        END_IF;
END_FUNCTION_BLOCK
