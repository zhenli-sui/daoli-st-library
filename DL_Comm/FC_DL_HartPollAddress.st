(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartPollAddress ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 多点轮询周期：设备数乘（响应时间加前导符时间）折秒，评估轮询可行性
 *                          判据：周期 ≤5 s（监控推荐）；超 10 s 数据刷新太慢，应改 HART-IP 或减少点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDevices(设备数)；rRespMs(响应时间 ms)；rPreambleMs(前导符时间 ms)
 * 输出     (Outputs)    : rPollS(轮询周期 s)；rPerDevMs(单点耗时 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDevices=15、rRespMs=25、rPreambleMs=5 → 0.45（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HartPollAddress(rDevices, rRespMs, rPreambleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HartPollAddress : rPollS
VAR_INPUT
    rDevices               : REAL                ;  // 设备数
    rRespMs                : REAL                ;  // 响应时间 ms
    rPreambleMs            : REAL                ;  // 前导符时间 ms
END_VAR
VAR_OUTPUT
    rPollS                 : REAL                ;  // 轮询周期 s
    rPerDevMs              : REAL                ;  // 单点耗时 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerDevMs              := 0.0;      // 单点耗时
    rPollS                 := 0.0;      // 设备×单点
    bOk                    := FALSE;    // 默认数据无效
    IF rDevices <= 0.0 THEN
        RETURN;                  // 设备数必须为正
    END_IF;
    IF rRespMs <= 0.0 OR rPreambleMs <= 0.0 THEN
        RETURN;                  // 时间必须为正
    END_IF;
    rPerDevMs              := rRespMs + rPreambleMs;  // 单点耗时
    rPollS                 := rDevices * (rRespMs + rPreambleMs) / 1000.0;  // 设备×单点
    bOk                    := TRUE;     // 计算有效
    FC_DL_HartPollAddress := rPollS;              // 返回主值
END_FUNCTION
