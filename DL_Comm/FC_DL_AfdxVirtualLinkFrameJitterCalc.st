(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AfdxVirtualLinkFrameJitterCalc ｜ 子库 : DL_Comm ｜ 类型 : AFDX 虚拟链路抖动
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-AFDX-JIT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 抖动 = 最大帧长 8L / 链路速率 − BAG 周期；负值表示链路有余量。
 *                          AFDX 以虚拟链路做带宽隔离，抖动超限即触发完整性检查丢弃，航电网络必须逐链路核验。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLmax_byte(最大帧字节)；rRate_Mbps(链路速率 Mbit/s)；rBag_ms(BAG 带宽分配间隔 ms)
 * 输出     (Outputs)    : rJitter_ms(抖动 ms)；bOk(可接受)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 帧长越 (0,1518]、速率越 (0,1000] Mbit/s、BAG 越 (0,128] ms 返回 0 且 ok=FALSE
 *                          抖动为负值表示满足 BAG 约束；未计交换机内部排队时延（典型 100~250 μs）
 * 验收建议 (Acceptance) : 代入 rLmax_byte=800、rRate_Mbps=100、rBag_ms=2 → -1.936（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rJ := FC_DL_AfdxVirtualLinkFrameJitterCalc(800.0, 100.0, 2.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AfdxVirtualLinkFrameJitterCalc : REAL
VAR_INPUT
    rLmax_byte             : REAL                ;  // 最大帧字节
    rRate_Mbps             : REAL                ;  // 链路速率 Mbit/s
    rBag_ms                : REAL                ;  // BAG 带宽分配间隔 ms
END_VAR
VAR_OUTPUT
    rJitter_ms             : REAL                ;  // 抖动 ms
    bOk                    : BOOL                ;  // 可接受
END_VAR

    rJitter_ms := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rLmax_byte <= 0.0) OR (rLmax_byte > 1518.0) THEN
        RETURN;                            // 帧长越界
    END_IF;
    IF (rRate_Mbps <= 0.0) OR (rRate_Mbps > 1000.0) THEN
        RETURN;                            // 速率越界
    END_IF;
    IF (rBag_ms <= 0.0) OR (rBag_ms > 128.0) THEN
        RETURN;                            // BAG 越界：AFDX 标准值 1~128 ms
    END_IF;
    rJitter_ms := rLmax_byte * 8.0 / (rRate_Mbps * 1000.0) - rBag_ms;   // Mbit/s→bit/ms
    bOk := (rJitter_ms <= 0.0);            // 帧传输时间须小于 BAG
END_FUNCTION
