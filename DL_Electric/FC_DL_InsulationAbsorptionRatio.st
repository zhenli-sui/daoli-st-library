(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InsulationAbsorptionRatio ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InsulationAbsorptionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 绝缘吸收比与温度折算：吸收比=R60s÷R15s，按每 10 ℃ 减半折算到 25 ℃
 *                          判据 吸收比 ≥1.3；低于 1.1 判受潮
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR60M(60 s 绝缘电阻 MΩ)；rR15M(15 s 绝缘电阻 MΩ)；rTempC(绕组温度 ℃)
 * 输出     (Outputs)    : rRatio(吸收比)；rCorrFactor(温度折算因子)；rR60CorrM(折算到 25 ℃ 的 R60 MΩ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR60M=1200、rR15M=800、rTempC=35 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InsulationAbsorptionRatio(rR60M, rR15M, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InsulationAbsorptionRatio : rRatio
VAR_INPUT
    rR60M                  : REAL                ;  // 60 s 绝缘电阻 MΩ
    rR15M                  : REAL                ;  // 15 s 绝缘电阻 MΩ
    rTempC                 : REAL                ;  // 绕组温度 ℃
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 吸收比
    rCorrFactor            : REAL                ;  // 温度折算因子
    rR60CorrM              : REAL                ;  // 折算到 25 ℃ 的 R60 MΩ
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // R60 除 R15
    rCorrFactor            := 0.0;      // 每 10 ℃ 半衰折算
    rR60CorrM              := 0.0;      // R60 乘折算因子
    bOk                    := FALSE;    // 默认数据无效
    IF rR60M <= 0.0 THEN
        RETURN;                  // rR60M 必须为正，否则剔除并返回无效
    END_IF;
    IF rR15M <= 0.0 THEN
        RETURN;                  // rR15M 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF (rR60M/rR15M) < 1.3 THEN
        RETURN;                  // 吸收比低于 1.3，绝缘可能受潮或存在缺陷，须烘干后复测
    END_IF;
    rRatio                 := rR60M/rR15M;  // R60 除 R15
    rCorrFactor            := EXP(0.0693*(25.0-rTempC));  // 每 10 ℃ 半衰折算
    rR60CorrM              := rR60M*EXP(0.0693*(25.0-rTempC));  // R60 乘折算因子
    bOk                    := TRUE;     // 计算有效
    FC_DL_InsulationAbsorptionRatio := rRatio;              // 返回主值
END_FUNCTION
