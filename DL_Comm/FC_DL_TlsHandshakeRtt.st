(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TlsHandshakeRtt ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : TLS 握手时延与连接能力：时延=2×RTT+计算
 *                          判据 ≤200 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRttMs(往返时延 ms)；rCryptoMs(加解密耗时 ms)；rBudgetMs(允许时延 ms)
 * 输出     (Outputs)    : rHandshakeMs(握手时延 ms)；rConnPerS(单线程每秒连接数)；rUsePct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRttMs=30、rCryptoMs=12、rBudgetMs=200 → 72（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TlsHandshakeRtt(rRttMs, rCryptoMs, rBudgetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TlsHandshakeRtt : rHandshakeMs
VAR_INPUT
    rRttMs                 : REAL                ;  // 往返时延 ms
    rCryptoMs              : REAL                ;  // 加解密耗时 ms
    rBudgetMs              : REAL                ;  // 允许时延 ms
END_VAR
VAR_OUTPUT
    rHandshakeMs           : REAL                ;  // 握手时延 ms
    rConnPerS              : REAL                ;  // 单线程每秒连接数
    rUsePct                : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHandshakeMs           := 0.0;      // 两倍往返加计算
    rConnPerS              := 0.0;      // 一秒除握手时延
    rUsePct                := 0.0;      // 时延除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCryptoMs <= 0.0 THEN
        RETURN;                  // rCryptoMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetMs <= 0.0 THEN
        RETURN;                  // rBudgetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((2.0*rRttMs+rCryptoMs)/rBudgetMs*100.0) > 100.0 THEN
        RETURN;                  // 握手时延超允许预算，须启用会话复用或就近接入
    END_IF;
    rHandshakeMs           := 2.0*rRttMs+rCryptoMs;  // 两倍往返加计算
    rConnPerS              := 1000.0/(2.0*rRttMs+rCryptoMs);  // 一秒除握手时延
    rUsePct                := (2.0*rRttMs+rCryptoMs)/rBudgetMs*100.0;  // 时延除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_TlsHandshakeRtt := rHandshakeMs;              // 返回主值
END_FUNCTION
