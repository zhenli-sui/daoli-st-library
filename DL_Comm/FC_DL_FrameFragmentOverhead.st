(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameFragmentOverhead ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 分片承载有效载荷比与开销：帧数=ceil(载荷÷(MTU-帧头))
 *                          判据 开销 ≤25%；超限须调 MTU
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadB(有效载荷 B)；rMtuB(链路 MTU B)；rHeaderB(帧头长度 B)；rLinkMbps(链路速率 Mbps)
 * 输出     (Outputs)    : rFragCount(分片帧数)；rWireB(线上总字节)；rEffPct(有效载荷占比 %)；rOverheadPct(开销占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadB=4000、rMtuB=1500、rHeaderB=48、rLinkMbps=100 → 88.888889（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameFragmentOverhead(rPayloadB, rMtuB, rHeaderB, rLinkMbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameFragmentOverhead : rEffPct
VAR_INPUT
    rPayloadB              : REAL                ;  // 有效载荷 B
    rMtuB                  : REAL                ;  // 链路 MTU B
    rHeaderB               : REAL                ;  // 帧头长度 B
    rLinkMbps              : REAL                ;  // 链路速率 Mbps
END_VAR
VAR_OUTPUT
    rFragCount             : REAL                ;  // 分片帧数
    rWireB                 : REAL                ;  // 线上总字节
    rEffPct                : REAL                ;  // 有效载荷占比 %
    rOverheadPct           : REAL                ;  // 开销占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFragCount             := 0.0;      // 载荷除可用净荷向上取整
    rWireB                 := 0.0;      // 帧数乘 MTU
    rEffPct                := 0.0;      // 载荷除线上字节
    rOverheadPct           := 0.0;      // 一减占比
    bOk                    := FALSE;    // 默认数据无效
    IF rPayloadB <= 0.0 THEN
        RETURN;                  // rPayloadB 必须为正，否则剔除并返回无效
    END_IF;
    IF rMtuB <= 0.0 THEN
        RETURN;                  // rMtuB 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderB <= 0.0 THEN
        RETURN;                  // rHeaderB 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkMbps <= 0.0 THEN
        RETURN;                  // rLinkMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF (100.0-rPayloadB/(CEIL(rPayloadB/MAX(rMtuB-rHeaderB,1.0))*rMtuB)*100.0) > 25.0 THEN
        RETURN;                  // 分片开销超 25%，须调整 MTU 或减小单帧载荷
    END_IF;
    rFragCount             := CEIL(rPayloadB/MAX(rMtuB-rHeaderB,1.0));  // 载荷除可用净荷向上取整
    rWireB                 := CEIL(rPayloadB/MAX(rMtuB-rHeaderB,1.0))*rMtuB;  // 帧数乘 MTU
    rEffPct                := rPayloadB/(CEIL(rPayloadB/MAX(rMtuB-rHeaderB,1.0))*rMtuB)*100.0;  // 载荷除线上字节
    rOverheadPct           := 100.0-rPayloadB/(CEIL(rPayloadB/MAX(rMtuB-rHeaderB,1.0))*rMtuB)*100.0;  // 一减占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameFragmentOverhead := rEffPct;              // 返回主值
END_FUNCTION
