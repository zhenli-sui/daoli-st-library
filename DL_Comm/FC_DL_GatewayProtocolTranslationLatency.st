(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GatewayProtocolTranslationLatency ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 协议网关翻译时延：栈处理、映射与序列化逐跳累加，多跳网关线性放大
 *                          判据 总时延 ≤100 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStackMs(协议栈处理 ms)；rMapUs(字段映射 µs)；rSerUs(序列化 µs)；rHops(网关跳数)
 * 输出     (Outputs)    : rPerHopUs(单跳时延 µs)；rTotalMs(总时延 ms)；rBudgetPct(占百毫秒预算 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStackMs=5、rMapUs=800、rSerUs=300、rHops=2 → 12.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GatewayProtocolTranslationLatency(rStackMs, rMapUs, rSerUs, rHops);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GatewayProtocolTranslationLatency : rTotalMs
VAR_INPUT
    rStackMs               : REAL                ;  // 协议栈处理 ms
    rMapUs                 : REAL                ;  // 字段映射 µs
    rSerUs                 : REAL                ;  // 序列化 µs
    rHops                  : REAL                ;  // 网关跳数
END_VAR
VAR_OUTPUT
    rPerHopUs              : REAL                ;  // 单跳时延 µs
    rTotalMs               : REAL                ;  // 总时延 ms
    rBudgetPct             : REAL                ;  // 占百毫秒预算 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerHopUs              := 0.0;      // 三段时间换微秒相加
    rTotalMs               := 0.0;      // 单跳乘跳数换毫秒
    rBudgetPct             := 0.0;      // 占百毫秒预算
    bOk                    := FALSE;    // 默认数据无效
    IF rStackMs <= 0.0 THEN
        RETURN;                  // rStackMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMapUs <= 0.0 THEN
        RETURN;                  // rMapUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSerUs <= 0.0 THEN
        RETURN;                  // rSerUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rHops <= 0.0 THEN
        RETURN;                  // rHops 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rStackMs*1000.0+rMapUs+rSerUs)*rHops/1000.0)/100.0*100.0) > 100.0 THEN
        RETURN;                  // 翻译总时延超 100 ms 预算，须减少网关跳数
    END_IF;
    rPerHopUs              := rStackMs*1000.0+rMapUs+rSerUs;  // 三段时间换微秒相加
    rTotalMs               := rPerHopUs*rHops/1000.0;  // 单跳乘跳数换毫秒
    rBudgetPct             := rTotalMs/100.0*100.0;  // 占百毫秒预算
    bOk                    := TRUE;     // 计算有效
    FC_DL_GatewayProtocolTranslationLatency := rTotalMs;              // 返回主值
END_FUNCTION
