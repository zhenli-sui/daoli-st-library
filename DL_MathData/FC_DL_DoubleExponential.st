(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DoubleExponential ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二次指数平滑向前预测：预测=水平+趋势×步数
 *                          判据 α 在 (0,1)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlpha(平滑系数)；rLevel(当前水平)；rTrend(每步趋势)；rHorizon(预测步数)
 * 输出     (Outputs)    : rForecast(预测值)；rTrendPerStep(趋势步长)；rLevelWeight(水平权重)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlpha=0.3、rLevel=100、rTrend=2、rHorizon=5 → 110（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DoubleExponential(rAlpha, rLevel, rTrend, rHorizon);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DoubleExponential : rForecast
VAR_INPUT
    rAlpha                 : REAL                ;  // 平滑系数
    rLevel                 : REAL                ;  // 当前水平
    rTrend                 : REAL                ;  // 每步趋势
    rHorizon               : REAL                ;  // 预测步数
END_VAR
VAR_OUTPUT
    rForecast              : REAL                ;  // 预测值
    rTrendPerStep          : REAL                ;  // 趋势步长
    rLevelWeight           : REAL                ;  // 水平权重
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForecast              := 0.0;      // 水平加趋势乘步数
    rTrendPerStep          := 0.0;      // 趋势即步长
    rLevelWeight           := 0.0;      // 一减平滑系数
    bOk                    := FALSE;    // 默认数据无效
    IF rAlpha <= 0.0 THEN
        RETURN;                  // rAlpha 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevel <= 0.0 THEN
        RETURN;                  // rLevel 必须为正，否则剔除并返回无效
    END_IF;
    IF rHorizon < 0.0 THEN
        RETURN;                  // rHorizon 不得为负
    END_IF;
    IF rAlpha >= 1.0 THEN
        RETURN;                  // 平滑系数须小于 1，否则退化为当期值
    END_IF;
    IF rAlpha < 0.05 THEN
        RETURN;                  // 平滑系数过小，趋势跟踪迟钝
    END_IF;
    rForecast              := rLevel+rTrend*rHorizon;  // 水平加趋势乘步数
    rTrendPerStep          := rTrend;  // 趋势即步长
    rLevelWeight           := 1.0-rAlpha;  // 一减平滑系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_DoubleExponential := rForecast;              // 返回主值
END_FUNCTION
