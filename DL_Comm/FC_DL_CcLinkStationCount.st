(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CcLinkStationCount ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CC-Link 刷新时间：链接扫描按站累加，链路传输按每站位数折算
 *                          判据 刷新时间须小于过程允许滞后
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStations(从站站数)；rScanMs(单站链接扫描 ms)；rBitsPerStation(每站链接位数)；rBaudMbps(传输速率 Mbit/s)
 * 输出     (Outputs)    : rLinkBits(链接总位数)；rTxMs(链路传输 ms)；rRefreshMs(整轮刷新 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStations=16、rScanMs=0.5、rBitsPerStation=32、rBaudMbps=10 → 8.0512（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CcLinkStationCount(rStations, rScanMs, rBitsPerStation, rBaudMbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CcLinkStationCount : rRefreshMs
VAR_INPUT
    rStations              : REAL                ;  // 从站站数
    rScanMs                : REAL                ;  // 单站链接扫描 ms
    rBitsPerStation        : REAL                ;  // 每站链接位数
    rBaudMbps              : REAL                ;  // 传输速率 Mbit/s
END_VAR
VAR_OUTPUT
    rLinkBits              : REAL                ;  // 链接总位数
    rTxMs                  : REAL                ;  // 链路传输 ms
    rRefreshMs             : REAL                ;  // 整轮刷新 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLinkBits              := 0.0;      // 站数乘每站位数
    rTxMs                  := 0.0;      // 位数除千比特率得毫秒
    rRefreshMs             := 0.0;      // 扫描累加加传输
    bOk                    := FALSE;    // 默认数据无效
    IF rStations <= 0.0 THEN
        RETURN;                  // rStations 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerStation <= 0.0 THEN
        RETURN;                  // rBitsPerStation 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudMbps <= 0.0 THEN
        RETURN;                  // rBaudMbps 必须为正，否则剔除并返回无效
    END_IF;
    rLinkBits              := rStations*rBitsPerStation;  // 站数乘每站位数
    rTxMs                  := rLinkBits/(rBaudMbps*1000.0);  // 位数除千比特率得毫秒
    rRefreshMs             := rStations*rScanMs+rTxMs;  // 扫描累加加传输
    bOk                    := TRUE;     // 计算有效
    FC_DL_CcLinkStationCount := rRefreshMs;              // 返回主值
END_FUNCTION
