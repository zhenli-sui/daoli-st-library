(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagEscalatorStepChainHealth
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   自动扶梯梯级链健康诊断。
 *   由梯级链伸长率、运行小时与噪声幅值合成健康评分，
 *   伸长率超限即给出更换告警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据梯级链伸长率限值（一般 ≤2 %）与链条磨损判定惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 伸长率 0..10 %；运行小时 0..100000 h；噪声幅值 0..200 %；伸长上限 0..5 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rElongPct         : REAL ｜ 梯级链伸长率 %
// [IN] rRunHour          : REAL ｜ 累计运行小时 h
// [IN] rNoisePct         : REAL ｜ 噪声幅值相对基准 %
// [IN] rElongMaxPct      : REAL ｜ 伸长率上限 %
// [OUT] rScore            : REAL ｜ 健康评分 0..100
// [OUT] iGrade            : DINT ｜ 分级 0=健康 1=注意 2=更换
// [OUT] bReplace          : BOOL ｜ 建议更换
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Score=100-伸长*20-噪声*0.3-运行小时/2000；伸长超限直接判更换
// 调用示例 / usage:
//   fbEsc(bEn := TRUE, rElongPct := 1.2, rRunHour := 18000.0, rNoisePct := 120.0, rElongMaxPct := 2.0);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagEscalatorStepChainHealth
VAR_INPUT
    bEn          : BOOL   ; // 使能
    rElongPct    : REAL   ; // 梯级链伸长率 %
    rRunHour     : REAL   ; // 累计运行小时 h
    rNoisePct    : REAL   ; // 噪声幅值相对基准 %
    rElongMaxPct : REAL   ; // 伸长率上限 %

END_VAR
VAR_OUTPUT
    rScore       : REAL   ; // 健康评分 0..100
    iGrade       : DINT   ; // 分级 0=健康 1=注意 2=更换
    bReplace     : BOOL   ; // 建议更换
    bOk          : BOOL   ; // 参数合法

END_VAR
        bOk := FALSE;
        IF (rElongPct < 0.0) OR (rElongPct > 10.0) THEN
            RETURN;
        END_IF;
        IF (rRunHour < 0.0) OR (rNoisePct < 0.0) THEN
            RETURN;
        END_IF;
        IF (rElongMaxPct <= 0.0) OR (rElongMaxPct > 5.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        (* 三项扣分：伸长权重最大，噪声次之，运行小时按 2000 h 折 1 分 *)
        rScore := 100.0 - rElongPct * 20.0 - rNoisePct * 0.3 - rRunHour / 2000.0;
        IF rScore < 0.0 THEN
            rScore := 0.0;
        END_IF;
        IF rElongPct > rElongMaxPct THEN
            iGrade := 2;
            bReplace := TRUE;
        ELSIF rScore < 70.0 THEN
            iGrade := 1;
            bReplace := FALSE;
        ELSE
            iGrade := 0;
            bReplace := FALSE;
        END_IF;
END_FUNCTION_BLOCK
