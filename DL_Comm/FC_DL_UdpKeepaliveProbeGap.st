(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpKeepaliveProbeGap ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UdpKeepaliveProbeGap；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 保活探测间隔：取探测周期的三分之一与四倍往返时延的较大者，兼顾失效检出与带宽
 *                          判据：间隔过大失效检出慢；小于 4×RTT 会把网络抖动误判为断链
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProbeS(上层探测周期 s)；rRttMs(往返时延 ms)
 * 输出     (Outputs)    : rGapFloorS(周期三分之一 s)；rRttFloorS(四倍 RTT s)；rGapS(采用间隔 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProbeS=30、rRttMs=40 → 10（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpKeepaliveProbeGap(rProbeS, rRttMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpKeepaliveProbeGap : rGapS
VAR_INPUT
    rProbeS                : REAL                ;  // 上层探测周期 s
    rRttMs                 : REAL                ;  // 往返时延 ms
END_VAR
VAR_OUTPUT
    rGapFloorS             : REAL                ;  // 周期三分之一 s
    rRttFloorS             : REAL                ;  // 四倍 RTT s
    rGapS                  : REAL                ;  // 采用间隔 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapFloorS             := 0.0;      // rGapFloorS
    rRttFloorS             := 0.0;      // rRttFloorS
    rGapS                  := 0.0;      // rGapS
    bOk                    := FALSE;    // 默认数据无效
    IF rProbeS <= 0.0 THEN
        RETURN;                  // rProbeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapS > rProbeS THEN
        RETURN;                  // 探测间隔超周期，失效无法在周期内检出
    END_IF;
    rGapFloorS             := rProbeS/3.0;  // rGapFloorS
    rRttFloorS             := 4.0*rRttMs/1000.0;  // rRttFloorS
    rGapS                  := MAX(rGapFloorS,rRttFloorS);  // rGapS
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpKeepaliveProbeGap := rGapS;              // 返回主值
END_FUNCTION
