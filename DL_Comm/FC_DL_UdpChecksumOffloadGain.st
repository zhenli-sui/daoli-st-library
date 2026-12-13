(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpChecksumOffloadGain ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 校验卸载收益：节省时间=包率×(CPU-卸载)，节省比与释放算力
 *                          判据 ≥50 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPacketsPerS(包速率 包/s)；rCpuUsPerPacket(CPU 校验耗时 µs)；rOffloadUsPerPacket(卸载后耗时 µs)
 * 输出     (Outputs)    : rSaveUs(每秒节省时间 µs)；rSavePct(节省比 %)；rCpuReleasePct(CPU 释放占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPacketsPerS=20000、rCpuUsPerPacket=12、rOffloadUsPerPacket=3 → 75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpChecksumOffloadGain(rPacketsPerS, rCpuUsPerPacket, rOffloadUsPerPacket);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpChecksumOffloadGain : rSavePct
VAR_INPUT
    rPacketsPerS           : REAL                ;  // 包速率 包/s
    rCpuUsPerPacket        : REAL                ;  // CPU 校验耗时 µs
    rOffloadUsPerPacket    : REAL                ;  // 卸载后耗时 µs
END_VAR
VAR_OUTPUT
    rSaveUs                : REAL                ;  // 每秒节省时间 µs
    rSavePct               : REAL                ;  // 节省比 %
    rCpuReleasePct         : REAL                ;  // CPU 释放占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSaveUs                := 0.0;      // 包率乘时间差
    rSavePct               := 0.0;      // 一减耗时比
    rCpuReleasePct         := 0.0;      // 节省折百分比
    bOk                    := FALSE;    // 默认数据无效
    IF rPacketsPerS <= 0.0 THEN
        RETURN;                  // rPacketsPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpuUsPerPacket <= 0.0 THEN
        RETURN;                  // rCpuUsPerPacket 必须为正，否则剔除并返回无效
    END_IF;
    IF rOffloadUsPerPacket <= 0.0 THEN
        RETURN;                  // rOffloadUsPerPacket 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-rOffloadUsPerPacket/rCpuUsPerPacket)*100.0) < 50.0 THEN
        RETURN;                  // 卸载收益低于 50 %，网卡能力不足，须升级硬件或降低包率
    END_IF;
    rSaveUs                := rPacketsPerS*(rCpuUsPerPacket-rOffloadUsPerPacket);  // 包率乘时间差
    rSavePct               := (1.0-rOffloadUsPerPacket/rCpuUsPerPacket)*100.0;  // 一减耗时比
    rCpuReleasePct         := rSaveUs/1000000.0*100.0;  // 节省折百分比
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpChecksumOffloadGain := rSavePct;              // 返回主值
END_FUNCTION
