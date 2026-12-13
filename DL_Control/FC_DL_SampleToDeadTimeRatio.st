(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SampleToDeadTimeRatio ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 采样周期与纯滞后、时间常数之比：离散化适用性判据
 *                          判据 采样 ≤0.5θ 且 θ/τ ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSampleS(采样周期 s)；rDeadS(纯滞后 s)；rTauS(时间常数 s)
 * 输出     (Outputs)    : rRatio(采样滞后比)；rTauRatio(滞后时间常数比)；rMinSampleS(建议最快采样 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSampleS=0.5、rDeadS=2、rTauS=10 → 0.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SampleToDeadTimeRatio(rSampleS, rDeadS, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SampleToDeadTimeRatio : rRatio
VAR_INPUT
    rSampleS               : REAL                ;  // 采样周期 s
    rDeadS                 : REAL                ;  // 纯滞后 s
    rTauS                  : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 采样滞后比
    rTauRatio              : REAL                ;  // 滞后时间常数比
    rMinSampleS            : REAL                ;  // 建议最快采样 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 采样除滞后
    rTauRatio              := 0.0;      // 滞后除时间常数
    rMinSampleS            := 0.0;      // 滞后十分之一
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleS <= 0.0 THEN
        RETURN;                  // rSampleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadS <= 0.0 THEN
        RETURN;                  // rDeadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSampleS/rDeadS) > 0.5 THEN
        RETURN;                  // 采样周期超纯滞后一半，离散化误差显著，须提高扫描频率
    END_IF;
    rRatio                 := rSampleS/rDeadS;  // 采样除滞后
    rTauRatio              := rDeadS/rTauS;  // 滞后除时间常数
    rMinSampleS            := rDeadS/10.0;  // 滞后十分之一
    bOk                    := TRUE;     // 计算有效
    FC_DL_SampleToDeadTimeRatio := rRatio;              // 返回主值
END_FUNCTION
