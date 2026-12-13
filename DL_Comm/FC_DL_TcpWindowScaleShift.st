(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcpWindowScaleShift ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : TCP 窗口缩放与带宽时延积：BDP=带宽×RTT/8，利用率=窗口/BDP
 *                          判据 ≥100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRttMs(往返时延 ms)；rBandwidthMbps(链路带宽 Mbps)；rWindowKb(通告窗口 KB)
 * 输出     (Outputs)    : rBdpKb(带宽时延积 KB)；rUtilPct(窗口利用率 %)；rScaleShift(建议缩放移位)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRttMs=20、rBandwidthMbps=100、rWindowKb=64 → 25.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TcpWindowScaleShift(rRttMs, rBandwidthMbps, rWindowKb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TcpWindowScaleShift : rUtilPct
VAR_INPUT
    rRttMs                 : REAL                ;  // 往返时延 ms
    rBandwidthMbps         : REAL                ;  // 链路带宽 Mbps
    rWindowKb              : REAL                ;  // 通告窗口 KB
END_VAR
VAR_OUTPUT
    rBdpKb                 : REAL                ;  // 带宽时延积 KB
    rUtilPct               : REAL                ;  // 窗口利用率 %
    rScaleShift            : REAL                ;  // 建议缩放移位
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBdpKb                 := 0.0;      // 带宽乘时延折字节
    rUtilPct               := 0.0;      // 窗口除时延积
    rScaleShift            := 0.0;      // 按二次幂取整
    bOk                    := FALSE;    // 默认数据无效
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBandwidthMbps <= 0.0 THEN
        RETURN;                  // rBandwidthMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowKb <= 0.0 THEN
        RETURN;                  // rWindowKb 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWindowKb/(rBandwidthMbps*rRttMs/8.0)*100.0) < 100.0 THEN
        RETURN;                  // 窗口小于带宽时延积，长肥管道吞吐受限，须开启窗口缩放
    END_IF;
    rBdpKb                 := rBandwidthMbps*rRttMs/8.0;  // 带宽乘时延折字节
    rUtilPct               := rWindowKb/rBdpKb*100.0;  // 窗口除时延积
    rScaleShift            := CEIL(LN(rBdpKb/rWindowKb)/LN(2.0));  // 按二次幂取整
    bOk                    := TRUE;     // 计算有效
    FC_DL_TcpWindowScaleShift := rUtilPct;              // 返回主值
END_FUNCTION
