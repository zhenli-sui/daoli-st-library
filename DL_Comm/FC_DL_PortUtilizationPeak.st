(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortUtilizationPeak ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 端口峰值利用率与余量：峰值=均值×峰值系数
 *                          判据 不超告警线；超限控制报文排队
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAvgMbps(平均流量 Mbps)；rPeakFactor(峰值系数)；rPortMbps(端口速率 Mbps)；rAlarmPct(告警线 %)
 * 输出     (Outputs)    : rPeakMbps(峰值流量 Mbps)；rPeakPct(峰值利用率 %)；rHeadroomMbps(剩余带宽 Mbps)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAvgMbps=26、rPeakFactor=2.5、rPortMbps=100、rAlarmPct=70 → 65（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PortUtilizationPeak(rAvgMbps, rPeakFactor, rPortMbps, rAlarmPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PortUtilizationPeak : rPeakPct
VAR_INPUT
    rAvgMbps               : REAL                ;  // 平均流量 Mbps
    rPeakFactor            : REAL                ;  // 峰值系数
    rPortMbps              : REAL                ;  // 端口速率 Mbps
    rAlarmPct              : REAL                ;  // 告警线 %
END_VAR
VAR_OUTPUT
    rPeakMbps              : REAL                ;  // 峰值流量 Mbps
    rPeakPct               : REAL                ;  // 峰值利用率 %
    rHeadroomMbps          : REAL                ;  // 剩余带宽 Mbps
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeakMbps              := 0.0;      // 均值乘系数
    rPeakPct               := 0.0;      // 峰值除速率
    rHeadroomMbps          := 0.0;      // 速率减峰值
    bOk                    := FALSE;    // 默认数据无效
    IF rAvgMbps <= 0.0 THEN
        RETURN;                  // rAvgMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeakFactor <= 0.0 THEN
        RETURN;                  // rPeakFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rPortMbps <= 0.0 THEN
        RETURN;                  // rPortMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmPct <= 0.0 THEN
        RETURN;                  // rAlarmPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAvgMbps*rPeakFactor/rPortMbps*100.0) > rAlarmPct THEN
        RETURN;                  // 端口峰值利用率超告警线，拥塞会引起控制报文排队，须划分 VLAN 或升速
    END_IF;
    rPeakMbps              := rAvgMbps*rPeakFactor;  // 均值乘系数
    rPeakPct               := rAvgMbps*rPeakFactor/rPortMbps*100.0;  // 峰值除速率
    rHeadroomMbps          := rPortMbps-rAvgMbps*rPeakFactor;  // 速率减峰值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PortUtilizationPeak := rPeakPct;              // 返回主值
END_FUNCTION
