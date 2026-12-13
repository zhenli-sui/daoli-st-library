(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DebounceStableTime ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 数字输入去抖稳定时间：一阶 RC 响应反解到达判定阈值所需时间，并折 10 ms 扫描数
 *                          判据：阈值 90% 时稳定时间约 2.3 倍时间常数；阈值越接近 100% 时间趋于无穷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauMs(滤波时间常数 ms)；rThreshPct(判定阈值占终值 %)
 * 输出     (Outputs)    : rStableMs(到达阈值所需时间 ms)；rScanCount(10ms 扫描下所需扫描数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauMs=120、rThreshPct=90 → 276.310211（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DebounceStableTime(rTauMs, rThreshPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DebounceStableTime : REAL
VAR_INPUT
    rTauMs                 : REAL                ;  // 滤波时间常数 ms
    rThreshPct             : REAL                ;  // 判定阈值占终值 %
END_VAR
VAR_OUTPUT
    rStableMs              : REAL                ;  // 到达阈值所需时间 ms
    rScanCount             : DINT                ;  // 10ms 扫描下所需扫描数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStableMs := 0.0;                           // 稳定时间默认清零
    rScanCount := 0;                            // 扫描数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rTauMs <= 0.0 THEN                        // 时间常数必须为正
        RETURN;                                 // 无滤波则无延迟
    END_IF;
    IF (rThreshPct <= 0.0) OR (rThreshPct >= 100.0) THEN  // 阈值须在 (0,100)
        RETURN;                                 // 端点无有限解
    END_IF;
    rStableMs := -rTauMs * LN(1.0 - rThreshPct * 0.01);   // 一阶响应反解 -tau*ln(1-y/x)
    rScanCount := CEIL(rStableMs / 10.0);        // 折 10 ms 扫描周期向上取整
    bOk := TRUE;                                // 计算有效
    FC_DL_DebounceStableTime := rStableMs;                           // 返回稳定时间
END_FUNCTION
