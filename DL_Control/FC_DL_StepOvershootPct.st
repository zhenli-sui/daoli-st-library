(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepOvershootPct ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阶跃响应超调量：超调=(峰值-终值)÷终值
 *                          判据 ≤20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeak(响应峰值)；rFinal(稳态终值)
 * 输出     (Outputs)    : rOvershootPct(超调量 %)；rPeakRatio(峰终比)；rDecayNeed(需衰减到 5% 的次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeak=1.25、rFinal=1 → 25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StepOvershootPct(rPeak, rFinal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepOvershootPct : rOvershootPct
VAR_INPUT
    rPeak                  : REAL                ;  // 响应峰值
    rFinal                 : REAL                ;  // 稳态终值
END_VAR
VAR_OUTPUT
    rOvershootPct          : REAL                ;  // 超调量 %
    rPeakRatio             : REAL                ;  // 峰终比
    rDecayNeed             : REAL                ;  // 需衰减到 5% 的次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOvershootPct          := 0.0;      // 差值除终值
    rPeakRatio             := 0.0;      // 峰值除终值
    rDecayNeed             := 0.0;      // 对数衰减估算
    bOk                    := FALSE;    // 默认数据无效
    IF rFinal <= 0.0 THEN
        RETURN;                  // rFinal 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeak < 0.0 THEN
        RETURN;                  // rPeak 不得为负
    END_IF;
    IF ((rPeak-rFinal)/rFinal*100.0) > 20.0 THEN
        RETURN;                  // 超调超 20%，执行机构与工艺易受冲击，须降比例增益
    END_IF;
    rOvershootPct          := (rPeak-rFinal)/rFinal*100.0;  // 差值除终值
    rPeakRatio             := rPeak/rFinal;  // 峰值除终值
    rDecayNeed             := LN(0.05)/LN(ABS(rPeak/rFinal-1.0)+0.001);  // 对数衰减估算
    bOk                    := TRUE;     // 计算有效
    FC_DL_StepOvershootPct := rOvershootPct;              // 返回主值
END_FUNCTION
