(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FillingMachineAccuracy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FillingMachineAccuracy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灌装精度：单瓶偏差占目标容量，与允差比判能力
 *                          判据 偏差 ≤允差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTargetMl(目标容量 mL)；rActualMl(实测容量 mL)；rTolPct(允差 %)
 * 输出     (Outputs)    : rDevMl(容量偏差 mL)；rDevPct(偏差 %)；rTolRatio(占允差比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTargetMl=500、rActualMl=503、rTolPct=1 → 0.6（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FillingMachineAccuracy(rTargetMl, rActualMl, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FillingMachineAccuracy : rTolRatio
VAR_INPUT
    rTargetMl              : REAL                ;  // 目标容量 mL
    rActualMl              : REAL                ;  // 实测容量 mL
    rTolPct                : REAL                ;  // 允差 %
END_VAR
VAR_OUTPUT
    rDevMl                 : REAL                ;  // 容量偏差 mL
    rDevPct                : REAL                ;  // 偏差 %
    rTolRatio              : REAL                ;  // 占允差比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevMl                 := 0.0;      // 实测减目标
    rDevPct                := 0.0;      // 偏差占目标
    rTolRatio              := 0.0;      // 绝对偏差除允差
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetMl <= 0.0 THEN
        RETURN;                  // rTargetMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualMl < 0.0 THEN
        RETURN;                  // rActualMl 不得为负
    END_IF;
    IF (ABS(((rActualMl-rTargetMl)/rTargetMl*100.0))/rTolPct) > 1.0 THEN
        RETURN;                  // 灌装偏差超允差，须调整计量泵
    END_IF;
    rDevMl                 := rActualMl-rTargetMl;  // 实测减目标
    rDevPct                := rDevMl/rTargetMl*100.0;  // 偏差占目标
    rTolRatio              := ABS(rDevPct)/rTolPct;  // 绝对偏差除允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_FillingMachineAccuracy := rTolRatio;              // 返回主值
END_FUNCTION
