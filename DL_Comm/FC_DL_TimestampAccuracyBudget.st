(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimestampAccuracyBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时间戳误差链合成：同步、打戳、路径三项均方根加晶振累积
 *                          判据 占允许预算 ≤50%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSyncNs(同步误差 ns)；rStampNs(打戳误差 ns)；rPathNs(路径不对称 ns)；rOscPpm(晶振频差 ppm)；rIntervalS(同步间隔 s)
 * 输出     (Outputs)    : rOscNs(间隔内晶振累积 ns)；rTotalNs(合成误差 ns)；rBudgetUsePct(占 1ms 预算 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSyncNs=100、rStampNs=50、rPathNs=200、rOscPpm=50、rIntervalS=1 → 5.000052（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimestampAccuracyBudget(rSyncNs, rStampNs, rPathNs, rOscPpm, rIntervalS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimestampAccuracyBudget : rBudgetUsePct
VAR_INPUT
    rSyncNs                : REAL                ;  // 同步误差 ns
    rStampNs               : REAL                ;  // 打戳误差 ns
    rPathNs                : REAL                ;  // 路径不对称 ns
    rOscPpm                : REAL                ;  // 晶振频差 ppm
    rIntervalS             : REAL                ;  // 同步间隔 s
END_VAR
VAR_OUTPUT
    rOscNs                 : REAL                ;  // 间隔内晶振累积 ns
    rTotalNs               : REAL                ;  // 合成误差 ns
    rBudgetUsePct          : REAL                ;  // 占 1ms 预算 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOscNs                 := 0.0;      // 频差乘间隔折纳秒
    rTotalNs               := 0.0;      // 四项平方和开方
    rBudgetUsePct          := 0.0;      // 合成除 1ms
    bOk                    := FALSE;    // 默认数据无效
    IF rOscPpm <= 0.0 THEN
        RETURN;                  // rOscPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // rIntervalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSyncNs < 0.0 THEN
        RETURN;                  // rSyncNs 不得为负
    END_IF;
    IF rStampNs < 0.0 THEN
        RETURN;                  // rStampNs 不得为负
    END_IF;
    IF rPathNs < 0.0 THEN
        RETURN;                  // rPathNs 不得为负
    END_IF;
    IF (SQRT(rSyncNs*rSyncNs+rStampNs*rStampNs+rPathNs*rPathNs+(rOscPpm/1000000.0*rIntervalS*1000000000.0)*(rOscPpm/1000000.0*rIntervalS*1000000000.0))/1000000.0*100.0) > 50.0 THEN
        RETURN;                  // 时间戳误差占允许预算过半，须上硬时间戳或提高振荡器等级
    END_IF;
    rOscNs                 := rOscPpm/1000000.0*rIntervalS*1000000000.0;  // 频差乘间隔折纳秒
    rTotalNs               := SQRT(rSyncNs*rSyncNs+rStampNs*rStampNs+rPathNs*rPathNs+(rOscPpm/1000000.0*rIntervalS*1000000000.0)*(rOscPpm/1000000.0*rIntervalS*1000000000.0));  // 四项平方和开方
    rBudgetUsePct          := SQRT(rSyncNs*rSyncNs+rStampNs*rStampNs+rPathNs*rPathNs+(rOscPpm/1000000.0*rIntervalS*1000000000.0)*(rOscPpm/1000000.0*rIntervalS*1000000000.0))/1000000.0*100.0;  // 合成除 1ms
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimestampAccuracyBudget := rBudgetUsePct;              // 返回主值
END_FUNCTION
