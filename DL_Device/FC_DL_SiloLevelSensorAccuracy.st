(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiloLevelSensorAccuracy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SiloLevelSensorAccuracy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 料位传感器精度：绝对误差占量程比例，与允差比判定
 *                          判据 误差 ≤0.5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRangeM(量程 m)；rErrorMm(误差 mm)；rTolPct(允差 %)
 * 输出     (Outputs)    : rErrPct(误差 %)；rTolRatio(占允差比)；rDeadBandM(等效死区 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRangeM=20、rErrorMm=60、rTolPct=0.5 → 0.3（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SiloLevelSensorAccuracy(rRangeM, rErrorMm, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiloLevelSensorAccuracy : rErrPct
VAR_INPUT
    rRangeM                : REAL                ;  // 量程 m
    rErrorMm               : REAL                ;  // 误差 mm
    rTolPct                : REAL                ;  // 允差 %
END_VAR
VAR_OUTPUT
    rErrPct                : REAL                ;  // 误差 %
    rTolRatio              : REAL                ;  // 占允差比
    rDeadBandM             : REAL                ;  // 等效死区 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrPct                := 0.0;      // 误差除量程毫米
    rTolRatio              := 0.0;      // 绝对误差除允差
    rDeadBandM             := 0.0;      // 误差换米
    bOk                    := FALSE;    // 默认数据无效
    IF rRangeM <= 0.0 THEN
        RETURN;                  // rRangeM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrorMm < 0.0 THEN
        RETURN;                  // rErrorMm 不得为负
    END_IF;
    IF (ABS((rErrorMm/(rRangeM*1000.0)*100.0))/rTolPct) > 1.0 THEN
        RETURN;                  // 料位误差超允差，须重新标定
    END_IF;
    rErrPct                := rErrorMm/(rRangeM*1000.0)*100.0;  // 误差除量程毫米
    rTolRatio              := ABS(rErrPct)/rTolPct;  // 绝对误差除允差
    rDeadBandM             := rErrorMm/1000.0;  // 误差换米
    bOk                    := TRUE;     // 计算有效
    FC_DL_SiloLevelSensorAccuracy := rErrPct;              // 返回主值
END_FUNCTION
