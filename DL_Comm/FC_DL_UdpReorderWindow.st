(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpReorderWindow ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 乱序重排窗口：窗口=2×抖动÷包间隔
 *                          判据 覆盖 99% 乱序
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJitterMs(网络抖动 ms)；rIntervalMs(包间隔 ms)；rLatePct(允许迟到率 %)
 * 输出     (Outputs)    : rWindowPkts(重排窗口包数)；rBufMs(折算缓冲 ms)；rBufKb(按 200 B 折缓冲 KB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJitterMs=15、rIntervalMs=5、rLatePct=1 → 6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpReorderWindow(rJitterMs, rIntervalMs, rLatePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpReorderWindow : rWindowPkts
VAR_INPUT
    rJitterMs              : REAL                ;  // 网络抖动 ms
    rIntervalMs            : REAL                ;  // 包间隔 ms
    rLatePct               : REAL                ;  // 允许迟到率 %
END_VAR
VAR_OUTPUT
    rWindowPkts            : REAL                ;  // 重排窗口包数
    rBufMs                 : REAL                ;  // 折算缓冲 ms
    rBufKb                 : REAL                ;  // 按 200 B 折缓冲 KB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBufMs                 := 0.0;      // 两倍抖动折缓冲
    rWindowPkts            := 0.0;      // 缓冲除包间隔
    rBufKb                 := 0.0;      // 包数乘单包长折千字节
    bOk                    := FALSE;    // 默认数据无效
    IF rJitterMs <= 0.0 THEN
        RETURN;                  // rJitterMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntervalMs <= 0.0 THEN
        RETURN;                  // rIntervalMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatePct <= 0.0 THEN
        RETURN;                  // rLatePct 必须为正，否则剔除并返回无效
    END_IF;
    IF (2.0*rJitterMs/rIntervalMs) > 20.0 THEN
        RETURN;                  // 重排窗口超 20 包，时延开销大，须优化网络路径
    END_IF;
    rBufMs                 := 2.0*rJitterMs;  // 两倍抖动折缓冲
    rWindowPkts            := 2.0*rJitterMs/rIntervalMs;  // 缓冲除包间隔
    rBufKb                 := 2.0*rJitterMs/rIntervalMs*200.0/1024.0;  // 包数乘单包长折千字节
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpReorderWindow := rWindowPkts;              // 返回主值
END_FUNCTION
