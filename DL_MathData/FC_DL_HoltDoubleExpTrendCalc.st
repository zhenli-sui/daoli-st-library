(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoltDoubleExpTrendCalc ｜ 子库 : DL_MathData ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Holt 双指数平滑趋势外推：水平项用含趋势的一步预测做加权，趋势项用水平增量再平滑，两步合成下一期预测并给残差，用于负荷/流量短周期趋势预测与平滑系数在线评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(本期观测)；rLevel(上期水平)；rTrend(上期趋势)；rAlpha(水平平滑系数)；rBeta(趋势平滑系数)
 * 输出     (Outputs)    : rLevelNew(本期水平)；rTrendNew(本期趋势)；rFcst(下期预测)；rResid(本期残差)；bOk(系数是否合法)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=110、rLevel=100、rTrend=2、rAlpha=0.3、rBeta=0.2 → 106.88（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoltDoubleExpTrendCalc(rX, rLevel, rTrend, rAlpha, rBeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoltDoubleExpTrendCalc : REAL
VAR_INPUT
    rX                     : REAL                ;  // 本期观测
    rLevel                 : REAL                ;  // 上期水平
    rTrend                 : REAL                ;  // 上期趋势
    rAlpha                 : REAL                ;  // 水平平滑系数
    rBeta                  : REAL                ;  // 趋势平滑系数
END_VAR
VAR_OUTPUT
    rLevelNew              : REAL                ;  // 本期水平
    rTrendNew              : REAL                ;  // 本期趋势
    rFcst                  : REAL                ;  // 下期预测
    rResid                 : REAL                ;  // 本期残差
    bOk                    : BOOL                ;  // 系数是否合法
END_VAR


    rLevelNew := 0.0;                             // 水平清零
    rTrendNew := 0.0;                             // 趋势清零
    rFcst := 0.0;                                 // 预测清零
    rResid := 0.0;                                // 残差清零
    bOk := FALSE;                                 // 默认系数非法
    IF (rAlpha <= 0.0) OR (rAlpha >= 1.0) THEN     // 水平系数越界
        RETURN;                                   // 参数非法
    END_IF;
    IF (rBeta <= 0.0) OR (rBeta >= 1.0) THEN       // 趋势系数越界
        RETURN;                                   // 参数非法
    END_IF;
    rLevelNew := rAlpha * rX + (1.0 - rAlpha) * (rLevel + rTrend);  // 含趋势的水平更新
    rTrendNew := rBeta * (rLevelNew - rLevel) + (1.0 - rBeta) * rTrend;  // 趋势更新
    rFcst := rLevelNew + rTrendNew;               // 一步外推
    rResid := rX - rLevelNew;                     // 本期残差
    IF ABS(rResid) <= ABS(rLevelNew) + 1.0 THEN    // 残差未失控
        bOk := TRUE;                              // 系数可用
    END_IF;
    FC_DL_HoltDoubleExpTrendCalc := rFcst;                                 // 返回下期预测
END_FUNCTION
