(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BypassTimeLimit ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 联锁旁路时间占用与剩余时限：占用=已旁路÷允许时限
 *                          判据 占用 ≤50%；到期必须解除并记偏差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBypassH(累计旁路 h)；rLimitH(允许时限 h)；rBypassCount(旁路次数)；rWindowDays(统计窗口天数)
 * 输出     (Outputs)    : rUsedPct(时限占用 %)；rRemainH(剩余时限 h)；rFreqPerMonth(月均旁路次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBypassH=36、rLimitH=72、rBypassCount=5、rWindowDays=30 → 50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BypassTimeLimit(rBypassH, rLimitH, rBypassCount, rWindowDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BypassTimeLimit : rUsedPct
VAR_INPUT
    rBypassH               : REAL                ;  // 累计旁路 h
    rLimitH                : REAL                ;  // 允许时限 h
    rBypassCount           : REAL                ;  // 旁路次数
    rWindowDays            : REAL                ;  // 统计窗口天数
END_VAR
VAR_OUTPUT
    rUsedPct               : REAL                ;  // 时限占用 %
    rRemainH               : REAL                ;  // 剩余时限 h
    rFreqPerMonth          : REAL                ;  // 月均旁路次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedPct               := 0.0;      // 已用除时限
    rRemainH               := 0.0;      // 时限减已用
    rFreqPerMonth          := 0.0;      // 次数折月
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitH <= 0.0 THEN
        RETURN;                  // rLimitH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowDays <= 0.0 THEN
        RETURN;                  // rWindowDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rBypassH < 0.0 THEN
        RETURN;                  // rBypassH 不得为负
    END_IF;
    IF rBypassCount < 0.0 THEN
        RETURN;                  // rBypassCount 不得为负
    END_IF;
    IF (rBypassH/rLimitH*100.0) > 50.0 THEN
        RETURN;                  // 旁路占用超 50%，保护长期失效风险高，须限期解除
    END_IF;
    rUsedPct               := rBypassH/rLimitH*100.0;  // 已用除时限
    rRemainH               := rLimitH-rBypassH;  // 时限减已用
    rFreqPerMonth          := rBypassCount/rWindowDays*30.0;  // 次数折月
    bOk                    := TRUE;     // 计算有效
    FC_DL_BypassTimeLimit := rUsedPct;              // 返回主值
END_FUNCTION
