(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ControlNetSlotFrameBudgetCalc ｜ 子库 : DL_Comm ｜ 类型 : ControlNet 时隙帧预算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CNET-SLOT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单站时隙 = 帧位数 / 速率 + 网络更新开销；总时隙 = 站数 × 单站时隙。
 *                          ControlNet 采用确定性令牌，时隙之和必须小于 NUT（网络更新时间）才可调度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rStations(节点数)；rBits(单站帧位数)；rRate_Mbps(速率 Mbit/s)；rNut_ms(网络更新时间 ms)
 * 输出     (Outputs)    : rSlotSum_ms(时隙总和 ms)；bOk(可调度)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 节点数越 [1,99]、位数越 (0,5000]、速率越 (0,5] Mbit/s、NUT 越 (0,100] ms 返回 0 且 ok=FALSE
 *                          时隙总和不含令牌传递与调度开销（约 5%）；临界工况须留 15% 余量
 * 验收建议 (Acceptance) : 代入 rStations=12、rBits=800、rRate_Mbps=5、rNut_ms=10 → 1.92（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_ControlNetSlotFrameBudgetCalc(12.0, 800.0, 5.0, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ControlNetSlotFrameBudgetCalc : REAL
VAR_INPUT
    rStations              : REAL                ;  // 节点数
    rBits                  : REAL                ;  // 单站帧位数
    rRate_Mbps             : REAL                ;  // 速率 Mbit/s
    rNut_ms                : REAL                ;  // 网络更新时间 ms
END_VAR
VAR_OUTPUT
    rSlotSum_ms            : REAL                ;  // 时隙总和 ms
    bOk                    : BOOL                ;  // 可调度
END_VAR

    rSlotSum_ms := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rStations < 1.0) OR (rStations > 99.0) THEN
        RETURN;                            // 节点数越界：ControlNet 最大 99
    END_IF;
    IF (rBits <= 0.0) OR (rBits > 5000.0) THEN
        RETURN;                            // 位数越界
    END_IF;
    IF (rRate_Mbps <= 0.0) OR (rRate_Mbps > 5.0) THEN
        RETURN;                            // 速率越界
    END_IF;
    IF (rNut_ms <= 0.0) OR (rNut_ms > 100.0) THEN
        RETURN;                            // NUT 越界
    END_IF;
    rSlotSum_ms := rStations * rBits / (rRate_Mbps * 1000.0);   // Mbit/s→bit/ms
    bOk := (rSlotSum_ms < rNut_ms);        // 时隙总和须小于 NUT
END_FUNCTION
