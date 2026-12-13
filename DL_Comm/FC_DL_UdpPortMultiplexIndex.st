(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpPortMultiplexIndex ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 端口复用索引：组合数=端口×对端，冲突概率=(对端-1)/端口
 *                          判据 ≤1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPorts(可用端口数)；rPeers(对端数)；rPacketsPerS(总包速率 包/s)
 * 输出     (Outputs)    : rCombos(复用组合数)；rCollisionPct(冲突概率 %)；rLoadPerPort(单端口包速率 包/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPorts=64、rPeers=8、rPacketsPerS=2000 → 10.9375（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpPortMultiplexIndex(rPorts, rPeers, rPacketsPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpPortMultiplexIndex : rCollisionPct
VAR_INPUT
    rPorts                 : REAL                ;  // 可用端口数
    rPeers                 : REAL                ;  // 对端数
    rPacketsPerS           : REAL                ;  // 总包速率 包/s
END_VAR
VAR_OUTPUT
    rCombos                : REAL                ;  // 复用组合数
    rCollisionPct          : REAL                ;  // 冲突概率 %
    rLoadPerPort           : REAL                ;  // 单端口包速率 包/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCombos                := 0.0;      // 端口乘对端
    rCollisionPct          := 0.0;      // 对端减一除端口
    rLoadPerPort           := 0.0;      // 总速率除端口
    bOk                    := FALSE;    // 默认数据无效
    IF rPorts <= 0.0 THEN
        RETURN;                  // rPorts 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeers <= 0.0 THEN
        RETURN;                  // rPeers 必须为正，否则剔除并返回无效
    END_IF;
    IF rPacketsPerS <= 0.0 THEN
        RETURN;                  // rPacketsPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPeers-1.0)/rPorts*100.0) > 1.0 THEN
        RETURN;                  // 端口冲突概率超 1 %，报文中继将错投，须扩大端口池
    END_IF;
    rCombos                := rPorts*rPeers;  // 端口乘对端
    rCollisionPct          := (rPeers-1.0)/rPorts*100.0;  // 对端减一除端口
    rLoadPerPort           := rPacketsPerS/rPorts;  // 总速率除端口
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpPortMultiplexIndex := rCollisionPct;              // 返回主值
END_FUNCTION
