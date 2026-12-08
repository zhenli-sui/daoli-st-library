(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBearingStageClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   轴承劣化阶段划分：按振动有效值相对基线的倍数分四阶段。
 *   阶段：<1.5 初期（润滑/微点蚀）、<3 发展（点蚀扩展）、<6 晚期（剥落）、≥6 失效。
 *   基线必须是同工况（同转速同负载）下的健康期统计值，跨工况比较无意义——
 *   本件在输出中给出基线有效性提示位（基线过低视为无效）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15243 失效阶段描述与振动烈度趋势分级工程惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 基线 0.001..100 mm/s；实测 0..1000 mm/s；输出倍数、阶段、建议动作
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBaselineRms       : REAL   ｜ 健康期基线有效值 mm/s
// [IN  ] rMeasRms           : REAL   ｜ 当前有效值 mm/s
// [IN  ] rSpeedRatio        : REAL   ｜ 当前转速/基线转速 比
// [OUT ] rFactor            : REAL   ｜ 相对基线倍数
// [OUT ] nStage             : INT    ｜ 1 初期/2 发展/3 晚期/4 失效
// [OUT ] nAction            : INT    ｜ 1 观察/2 加密监测/3 计划更换/4 立即停机
// [OUT ] bBaseValid         : BOOL   ｜ 基线有效性（转速比 0.9..1.1）
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: factor = meas/baseline；stage 1..4 by thresholds 1.5/3/6
// 调用示例 / usage:
//   bOk := FC_DL_DiagBearingStageClassify(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagBearingStageClassify : BOOL
VAR_INPUT
    rBaselineRms   : REAL   ;  // 健康期基线有效值 mm/s
    rMeasRms       : REAL   ;  // 当前有效值 mm/s
    rSpeedRatio    : REAL   ;  // 当前转速/基线转速 比

END_VAR
VAR_OUTPUT
    rFactor        : REAL   ;  // 相对基线倍数
    nStage         : INT    ;  // 1 初期/2 发展/3 晚期/4 失效
    nAction        : INT    ;  // 1 观察/2 加密监测/3 计划更换/4 立即停机
    bBaseValid     : BOOL   ;  // 基线有效性（转速比 0.9..1.1）
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_S1                : REAL   := 1.5        ;  // 初期上限倍数
    DL_S2                : REAL   := 3.0        ;  // 发展上限倍数
    DL_S3                : REAL   := 6.0        ;  // 晚期上限倍数
    DL_SPD_LO            : REAL   := 0.9        ;  // 转速比下限
    DL_SPD_HI            : REAL   := 1.1        ;  // 转速比上限
    DL_BASE_MIN          : REAL   := 0.001      ;  // 基线有效下限 mm/s

END_VAR
    bOk := FALSE;
    rFactor := 0.0;
    nStage := 1;
    nAction := 1;
    bBaseValid := FALSE;

    // 基线过低说明采集时设备几乎静止，任何比较都无意义
    IF rBaselineRms < DL_BASE_MIN THEN
        RETURN;
    END_IF;
    IF rMeasRms < 0.0 THEN
        RETURN;
    END_IF;

    rFactor := rMeasRms / rBaselineRms;

    // 转速比在 ±10% 内才认为基线可比
    IF (rSpeedRatio >= DL_SPD_LO) AND (rSpeedRatio <= DL_SPD_HI) THEN
        bBaseValid := TRUE;
    END_IF;

    // 四阶段判定
    IF rFactor >= DL_S3 THEN
        nStage := 4;
        nAction := 4;
    ELSIF rFactor >= DL_S2 THEN
        nStage := 3;
        nAction := 3;
    ELSIF rFactor >= DL_S1 THEN
        nStage := 2;
        nAction := 2;
    ELSE
        nStage := 1;
        nAction := 1;
    END_IF;

    // 转速不可比时阶段结论降级：只提示加密监测，不直接判更换
    IF NOT bBaseValid AND (nAction >= 3) THEN
        nAction := 2;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagBearingStageClassify := bOk;
END_FUNCTION
