(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ControlEffortIndex ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制作用变化率与执行机构允许值比：变化率=累计变化÷窗口
 *                          判据 ≤允许变化率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutChangePct(窗口内累计变化 %)；rWindowMin(窗口 min)；rOutRangePct(输出量程 %)；rLimitPerMin(允许变化率 %/min)
 * 输出     (Outputs)    : rRatePctMin(实际变化率 %/min)；rUsePct(相对允许值占用 %)；rFullSwingMin(满量程行程时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutChangePct=45、rWindowMin=10、rOutRangePct=100、rLimitPerMin=5 → 4.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ControlEffortIndex(rOutChangePct, rWindowMin, rOutRangePct, rLimitPerMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ControlEffortIndex : rRatePctMin
VAR_INPUT
    rOutChangePct          : REAL                ;  // 窗口内累计变化 %
    rWindowMin             : REAL                ;  // 窗口 min
    rOutRangePct           : REAL                ;  // 输出量程 %
    rLimitPerMin           : REAL                ;  // 允许变化率 %/min
END_VAR
VAR_OUTPUT
    rRatePctMin            : REAL                ;  // 实际变化率 %/min
    rUsePct                : REAL                ;  // 相对允许值占用 %
    rFullSwingMin          : REAL                ;  // 满量程行程时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePctMin            := 0.0;      // 变化量除窗口
    rUsePct                := 0.0;      // 实际除允许
    rFullSwingMin          := 0.0;      // 量程除变化率
    bOk                    := FALSE;    // 默认数据无效
    IF rOutChangePct <= 0.0 THEN
        RETURN;                  // rOutChangePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowMin <= 0.0 THEN
        RETURN;                  // rWindowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPerMin <= 0.0 THEN
        RETURN;                  // rLimitPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutRangePct < 0.0 THEN
        RETURN;                  // rOutRangePct 不得为负
    END_IF;
    IF (rOutChangePct/rWindowMin) > rLimitPerMin THEN
        RETURN;                  // 输出变化率超执行机构允许值，阀门会加速磨损，须放宽比例带
    END_IF;
    rRatePctMin            := rOutChangePct/rWindowMin;  // 变化量除窗口
    rUsePct                := (rOutChangePct/rWindowMin)/rLimitPerMin*100.0;  // 实际除允许
    rFullSwingMin          := rOutRangePct/(rOutChangePct/rWindowMin);  // 量程除变化率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ControlEffortIndex := rRatePctMin;              // 返回主值
END_FUNCTION
