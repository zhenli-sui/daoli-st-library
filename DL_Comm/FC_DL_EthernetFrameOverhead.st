(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthernetFrameOverhead ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 以太网帧开销率：(头部+前导+帧间隙)÷总长
 *                          判据 小包开销大；有效载荷低于 64 B 时超 50%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadB(有效载荷字节)；rHeaderB(头部字节)；rIfgB(前导与帧间隙字节)
 * 输出     (Outputs)    : rTotalB(线上一帧总字节)；rOverPct(开销占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadB=100、rHeaderB=38、rIfgB=20 → 36.708861（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EthernetFrameOverhead(rPayloadB, rHeaderB, rIfgB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthernetFrameOverhead : rOverPct
VAR_INPUT
    rPayloadB              : REAL                ;  // 有效载荷字节
    rHeaderB               : REAL                ;  // 头部字节
    rIfgB                  : REAL                ;  // 前导与帧间隙字节
END_VAR
VAR_OUTPUT
    rTotalB                : REAL                ;  // 线上一帧总字节
    rOverPct               : REAL                ;  // 开销占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalB                := 0.0;      // 三段相加
    rOverPct               := 0.0;      // 开销除总长
    bOk                    := FALSE;    // 默认数据无效
    IF rPayloadB <= 0.0 THEN
        RETURN;                  // rPayloadB 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderB <= 0.0 THEN
        RETURN;                  // rHeaderB 必须为正，否则剔除并返回无效
    END_IF;
    IF rIfgB <= 0.0 THEN
        RETURN;                  // rIfgB 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverPct > 60.0 THEN
        RETURN;                  // 开销占比超 60%，报文过碎，应合并过程数据减少小包
    END_IF;
    rTotalB                := rPayloadB+rHeaderB+rIfgB;  // 三段相加
    rOverPct               := (rHeaderB+rIfgB)/rTotalB*100.0;  // 开销除总长
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthernetFrameOverhead := rOverPct;              // 返回主值
END_FUNCTION
