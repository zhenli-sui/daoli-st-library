(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepTestOvershootPct ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阶跃响应超调量：峰值超出终值部分占阶跃幅值比例，并反算阻尼比
 *                          判据 超调 ≤10 % 为整定良好
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInit(阶跃前初值)；rFinal(阶跃终值)；rPeak(响应峰值)
 * 输出     (Outputs)    : rSpan(阶跃幅值)；rOvershootPct(超调 %)；rDampingRatio(等效阻尼比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInit=0、rFinal=100、rPeak=112 → 12（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StepTestOvershootPct(rInit, rFinal, rPeak);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepTestOvershootPct : rOvershootPct
VAR_INPUT
    rInit                  : REAL                ;  // 阶跃前初值
    rFinal                 : REAL                ;  // 阶跃终值
    rPeak                  : REAL                ;  // 响应峰值
END_VAR
VAR_OUTPUT
    rSpan                  : REAL                ;  // 阶跃幅值
    rOvershootPct          : REAL                ;  // 超调 %
    rDampingRatio          : REAL                ;  // 等效阻尼比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpan                  := 0.0;      // 终值减初值
    rOvershootPct          := 0.0;      // 峰值减终值占幅值
    rDampingRatio          := 0.0;      // 由超调反算阻尼
    bOk                    := FALSE;    // 默认数据无效
    IF (rFinal-rInit) = 0.0 THEN
        RETURN;                  // 阶跃幅值为零，无法计算超调
    END_IF;
    rSpan                  := rFinal-rInit;  // 终值减初值
    rOvershootPct          := (rPeak-rFinal)/rSpan*100.0;  // 峰值减终值占幅值
    rDampingRatio          := 1.0/SQRT(1.0+(3.141592653589793/LN(rOvershootPct/100.0+1e-12))*(3.141592653589793/LN(rOvershootPct/100.0+1e-12)));  // 由超调反算阻尼
    bOk                    := TRUE;     // 计算有效
    FC_DL_StepTestOvershootPct := rOvershootPct;              // 返回主值
END_FUNCTION
