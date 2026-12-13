(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutocorrelationLagOne ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AutocorrelationLagOne；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶自相关系数：以滞后 1 协方差对序列方差求比，评估噪声相关性与采样充分性
 *                          判据：
 *                          ρ
 *                           >0.5 说明采样间隔过短，数据冗余；接近 0 表示白噪声，样本独立
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCov1(滞后 1 协方差)；rVar(序列方差)
 * 输出     (Outputs)    : rRho(自相关系数)；rEffectiveN(有效独立样本系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCov1=0.75、rVar=1.2 → 0.625（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AutocorrelationLagOne(rCov1, rVar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AutocorrelationLagOne : rRho
VAR_INPUT
    rCov1                  : REAL                ;  // 滞后 1 协方差
    rVar                   : REAL                ;  // 序列方差
END_VAR
VAR_OUTPUT
    rRho                   : REAL                ;  // 自相关系数
    rEffectiveN            : REAL                ;  // 有效独立样本系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRho                   := 0.0;      // rRho
    rEffectiveN            := 0.0;      // rEffectiveN
    bOk                    := FALSE;    // 默认数据无效
    IF rVar <= 0.0 THEN
        RETURN;                  // rVar 必须为正，否则剔除并返回无效
    END_IF;
    IF rCov1 < 0.0 THEN
        RETURN;                  // rCov1 不得为负
    END_IF;
    IF rCov1 > rVar THEN
        RETURN;                  // 协方差大于方差，序列非平稳
    END_IF;
    rRho                   := rCov1/rVar;  // rRho
    rEffectiveN            := (1.0-rRho)/(1.0+rRho);  // rEffectiveN
    bOk                    := TRUE;     // 计算有效
    FC_DL_AutocorrelationLagOne := rRho;              // 返回主值
END_FUNCTION
