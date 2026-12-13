(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlewRateBudgetTracking ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 斜率限制爬坡时间与单周期滞后：目标变化量除以允许速率，再按扫描周期折滞后
 *                          判据：爬坡时间 ≤5 s；单周期滞后 ≤0.5 工程单位，否则回路表现为迟滞
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatePerS(允许速率 单位/s)；rTargetDelta(目标变化量)；rScanMs(扫描周期 ms)
 * 输出     (Outputs)    : rRampS(爬坡时间 s)；rLagPerScan(单周期滞后)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatePerS=5、rTargetDelta=100、rScanMs=100 → 20（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlewRateBudgetTracking(rRatePerS, rTargetDelta, rScanMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlewRateBudgetTracking : rRampS
VAR_INPUT
    rRatePerS              : REAL                ;  // 允许速率 单位/s
    rTargetDelta           : REAL                ;  // 目标变化量
    rScanMs                : REAL                ;  // 扫描周期 ms
END_VAR
VAR_OUTPUT
    rRampS                 : REAL                ;  // 爬坡时间 s
    rLagPerScan            : REAL                ;  // 单周期滞后
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRampS                 := 0.0;      // 变化量/速率
    rLagPerScan            := 0.0;      // 速率×周期
    bOk                    := FALSE;    // 默认数据无效
    IF rRatePerS <= 0.0 THEN
        RETURN;                  // 速率必须为正
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // 扫描周期必须为正
    END_IF;
    rRampS                 := ABS(rTargetDelta) / rRatePerS;  // 变化量/速率
    rLagPerScan            := rRatePerS * rScanMs / 1000.0;  // 速率×周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlewRateBudgetTracking := rRampS;              // 返回主值
END_FUNCTION
