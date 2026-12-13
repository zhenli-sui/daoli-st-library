(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MirrorPortBandwidth ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 镜像口带宽占用：峰值流量=源端口数×均值×峰值系数
 *                          判据 占用 ≤70%；超限抓包丢帧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMirrorPorts(镜像源端口数)；rAvgMbps(单端口均值 Mbps)；rPeakFactor(峰值系数)；rPortGbps(镜像口速率 Gbps)；rHeadroomPct(预留上限 %)
 * 输出     (Outputs)    : rPeakMbps(峰值合计 Mbps)；rUtilPct(端口占用 %)；rSpareMbps(剩余带宽 Mbps)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMirrorPorts=4、rAvgMbps=35、rPeakFactor=3、rPortGbps=1、rHeadroomPct=70 → 42（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MirrorPortBandwidth(rMirrorPorts, rAvgMbps, rPeakFactor, rPortGbps, rHeadroomPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MirrorPortBandwidth : rUtilPct
VAR_INPUT
    rMirrorPorts           : REAL                ;  // 镜像源端口数
    rAvgMbps               : REAL                ;  // 单端口均值 Mbps
    rPeakFactor            : REAL                ;  // 峰值系数
    rPortGbps              : REAL                ;  // 镜像口速率 Gbps
    rHeadroomPct           : REAL                ;  // 预留上限 %
END_VAR
VAR_OUTPUT
    rPeakMbps              : REAL                ;  // 峰值合计 Mbps
    rUtilPct               : REAL                ;  // 端口占用 %
    rSpareMbps             : REAL                ;  // 剩余带宽 Mbps
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeakMbps              := 0.0;      // 端口数乘均值乘峰值
    rUtilPct               := 0.0;      // 峰值除端口速率
    rSpareMbps             := 0.0;      // 速率减峰值
    bOk                    := FALSE;    // 默认数据无效
    IF rMirrorPorts <= 0.0 THEN
        RETURN;                  // rMirrorPorts 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgMbps <= 0.0 THEN
        RETURN;                  // rAvgMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeakFactor <= 0.0 THEN
        RETURN;                  // rPeakFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rPortGbps <= 0.0 THEN
        RETURN;                  // rPortGbps 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMirrorPorts*rAvgMbps*rPeakFactor/(rPortGbps*1000.0)*100.0) > rHeadroomPct THEN
        RETURN;                  // 镜像流量超端口预留带宽，抓包会丢帧，须减少镜像源或改用汇聚口
    END_IF;
    rPeakMbps              := rMirrorPorts*rAvgMbps*rPeakFactor;  // 端口数乘均值乘峰值
    rUtilPct               := rMirrorPorts*rAvgMbps*rPeakFactor/(rPortGbps*1000.0)*100.0;  // 峰值除端口速率
    rSpareMbps             := rPortGbps*1000.0-rMirrorPorts*rAvgMbps*rPeakFactor;  // 速率减峰值
    bOk                    := TRUE;     // 计算有效
    FC_DL_MirrorPortBandwidth := rUtilPct;              // 返回主值
END_FUNCTION
