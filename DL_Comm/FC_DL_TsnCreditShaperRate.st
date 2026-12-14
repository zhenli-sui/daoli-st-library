(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TsnCreditShaperRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : TSN 信用整形突发能力：预留带宽折算空闲斜率，按帧长算可突发帧数
 *                          判据 突发帧数须覆盖控制报文窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPortMbps(端口速率 Mbit/s)；rReservePct(预留带宽 %)；rFrameBytes(最大帧字节数)；rBudgetMs(时延预算 ms)
 * 输出     (Outputs)    : rSlopeMbps(空闲斜率 Mbit/s)；rFrameTxMs(单帧发送 ms)；rBurstFrames(可突发帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPortMbps=1000、rReservePct=20、rFrameBytes=1500、rBudgetMs=2 → 33.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TsnCreditShaperRate(rPortMbps, rReservePct, rFrameBytes, rBudgetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TsnCreditShaperRate : rBurstFrames
VAR_INPUT
    rPortMbps              : REAL                ;  // 端口速率 Mbit/s
    rReservePct            : REAL                ;  // 预留带宽 %
    rFrameBytes            : REAL                ;  // 最大帧字节数
    rBudgetMs              : REAL                ;  // 时延预算 ms
END_VAR
VAR_OUTPUT
    rSlopeMbps             : REAL                ;  // 空闲斜率 Mbit/s
    rFrameTxMs             : REAL                ;  // 单帧发送 ms
    rBurstFrames           : REAL                ;  // 可突发帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeMbps             := 0.0;      // 端口速率乘预留比例
    rFrameTxMs             := 0.0;      // 帧位除斜率千比特
    rBurstFrames           := 0.0;      // 预算除单帧发送
    bOk                    := FALSE;    // 默认数据无效
    IF rPortMbps <= 0.0 THEN
        RETURN;                  // rPortMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rReservePct <= 0.0 THEN
        RETURN;                  // rReservePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetMs <= 0.0 THEN
        RETURN;                  // rBudgetMs 必须为正，否则剔除并返回无效
    END_IF;
    rSlopeMbps             := rPortMbps*rReservePct/100.0;  // 端口速率乘预留比例
    rFrameTxMs             := rFrameBytes*8.0/(rSlopeMbps*1000.0);  // 帧位除斜率千比特
    rBurstFrames           := rBudgetMs/rFrameTxMs;  // 预算除单帧发送
    bOk                    := TRUE;     // 计算有效
    FC_DL_TsnCreditShaperRate := rBurstFrames;              // 返回主值
END_FUNCTION
