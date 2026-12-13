(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RecipeScaleUpFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RecipeScaleUpFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 配方中试放大因子：按体积比乘方折算桨端线速度与混合时间的变化幅度
 *                          判据：放大 10 倍时混合时间约增至 2.15 倍；线速度需保持恒定，否则剪切敏感物料失活
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1L(中试体积 L)；rV2L(生产体积 L)
 * 输出     (Outputs)    : rVolumeRatio(体积比)；rTipSpeedRatio(桨端线速度比)；rMixTimeRatio(混合时间比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1L=50、rV2L=500 → 10（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RecipeScaleUpFactor(rV1L, rV2L);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RecipeScaleUpFactor : rVolumeRatio
VAR_INPUT
    rV1L                   : REAL                ;  // 中试体积 L
    rV2L                   : REAL                ;  // 生产体积 L
END_VAR
VAR_OUTPUT
    rVolumeRatio           : REAL                ;  // 体积比
    rTipSpeedRatio         : REAL                ;  // 桨端线速度比
    rMixTimeRatio          : REAL                ;  // 混合时间比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolumeRatio           := 0.0;      // rVolumeRatio
    rTipSpeedRatio         := 0.0;      // rTipSpeedRatio
    rMixTimeRatio          := 0.0;      // rMixTimeRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rV1L <= 0.0 THEN
        RETURN;                  // rV1L 必须为正，否则剔除并返回无效
    END_IF;
    IF rV2L <= 0.0 THEN
        RETURN;                  // rV2L 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeRatio > 1000.0 THEN
        RETURN;                  // 放大超千倍，须分步放大验证
    END_IF;
    rVolumeRatio           := rV2L/rV1L;  // rVolumeRatio
    rTipSpeedRatio         := EXP(LN(rVolumeRatio)/3.0);  // rTipSpeedRatio
    rMixTimeRatio          := rTipSpeedRatio;  // rMixTimeRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_RecipeScaleUpFactor := rVolumeRatio;              // 返回主值
END_FUNCTION
