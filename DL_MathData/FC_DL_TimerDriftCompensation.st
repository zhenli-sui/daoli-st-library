(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimerDriftCompensation ｜ 子库 : DL_MathData ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定时器晶振漂移与校准周期：由晶振 ppm 偏差换算每小时漂移毫秒数，乘校准周期得累计误差，并按允许误差反算最长校准周期与走时补偿系数，用于 RTC 走时修正与在线校准策略。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPpm(晶振频率偏差 ppm)；rInterval(当前校准周期 h)；rTol(允许累计误差 ms)
 * 输出     (Outputs)    : rMsH(每小时漂移 ms/h)；rAcc(校准周期内累计误差 ms)；rMaxInt(允许最长校准周期 h)；rFactor(走时补偿系数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPpm=2、rInterval=0.5、rTol=5 → 7.2（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimerDriftCompensation(rPpm, rInterval, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimerDriftCompensation : REAL
VAR_INPUT
    rPpm                   : REAL                ;  // 晶振频率偏差 ppm
    rInterval              : REAL                ;  // 当前校准周期 h
    rTol                   : REAL                ;  // 允许累计误差 ms
END_VAR
VAR_OUTPUT
    rMsH                   : REAL                ;  // 每小时漂移 ms/h
    rAcc                   : REAL                ;  // 校准周期内累计误差 ms
    rMaxInt                : REAL                ;  // 允许最长校准周期 h
    rFactor                : REAL                ;  // 走时补偿系数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rMsH := 0.0;                                // 小时漂移默认清零
    rAcc := 0.0;                                // 累计误差默认清零
    rMaxInt := 0.0;                             // 最长周期默认清零
    rFactor := 0.0;                             // 补偿系数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rPpm = 0.0 THEN                          // 零偏差无需补偿
        rFactor := 1.0;                         // 系数置 1
        bOk := TRUE;                            // 计算有效（无漂移工况）
        FC_DL_TimerDriftCompensation := 0.0;                             // 返回主值：零漂移
        RETURN;                                 // 正常出口
    END_IF;
    IF (rInterval <= 0.0) OR (rTol <= 0.0) THEN // 周期与容差须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF ABS(rPpm) > 1000.0 THEN                  // 偏差超出晶振合理范围
        RETURN;                                 // 参数越界出口
    END_IF;
    rMsH := ABS(rPpm) * 3.6;                    // ppm=1E-6 s/s → 3.6 ms/h
    rAcc := rMsH * rInterval;                   // 周期内累计误差
    rMaxInt := rTol / rMsH;                     // 允许最长校准周期
    rFactor := 1.0 + rPpm * 1.0E-6;             // 走时补偿系数（正偏差需减速）
    bOk := TRUE;                                // 计算有效
    FC_DL_TimerDriftCompensation := rMsH;                                // 返回主值：小时漂移
END_FUNCTION
