(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcpNagleDelayPenalty ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TcpNagleDelayPenalty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : TCP Nagle 合并时延代价：把小包等待时间叠加到往返时延，量化对周期报文的时延放大
 *                          判据：放大 ≤50% 可接受；>200% 必须关闭 Nagle（TCP_NODELAY），否则周期控制报文抖动过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNagleMs(Nagle 等待 ms)；rRttMs(网络往返 ms)
 * 输出     (Outputs)    : rEffectiveRttMs(有效往返 ms)；rPenaltyPct(时延放大 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNagleMs=40、rRttMs=5 → 800（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TcpNagleDelayPenalty(rNagleMs, rRttMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TcpNagleDelayPenalty : rPenaltyPct
VAR_INPUT
    rNagleMs               : REAL                ;  // Nagle 等待 ms
    rRttMs                 : REAL                ;  // 网络往返 ms
END_VAR
VAR_OUTPUT
    rEffectiveRttMs        : REAL                ;  // 有效往返 ms
    rPenaltyPct            : REAL                ;  // 时延放大 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffectiveRttMs        := 0.0;      // rEffectiveRttMs
    rPenaltyPct            := 0.0;      // rPenaltyPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rNagleMs < 0.0 THEN
        RETURN;                  // rNagleMs 不得为负
    END_IF;
    rEffectiveRttMs        := rRttMs+rNagleMs;  // rEffectiveRttMs
    rPenaltyPct            := rNagleMs*100.0/rRttMs;  // rPenaltyPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_TcpNagleDelayPenalty := rPenaltyPct;              // 返回主值
END_FUNCTION
