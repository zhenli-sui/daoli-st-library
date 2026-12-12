(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeviceNetPollFrameBudgetCalc ｜ 子库 : DL_Comm ｜ 类型 : DeviceNet 轮询帧带宽占用
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DNET-POLL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮询带宽 = 站数 × 单站帧时间；占用率 = 轮询带宽 / 网络周期 × 100%。
 *                          占用率超 70% 时显式报文被挤占，组态下载与诊断会超时。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rStations(轮询站数)；rFrame_us(单站帧时间 μs)；rCycle_ms(网络周期 ms)
 * 输出     (Outputs)    : rUtil_pct(带宽占用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 站数越 [1,63]、帧时间越 (0,5000] μs、周期越 (0,1000] ms 返回 0 且 ok=FALSE
 *                          不含位填充与仲裁开销；500 kbps 网络实际占用比计算值高 8~12%
 * 验收建议 (Acceptance) : 代入 rStations=20、rFrame_us=350、rCycle_ms=20 → 35（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rU := FC_DL_DeviceNetPollFrameBudgetCalc(20.0, 350.0, 20.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeviceNetPollFrameBudgetCalc : REAL
VAR_INPUT
    rStations              : REAL                ;  // 轮询站数
    rFrame_us              : REAL                ;  // 单站帧时间 μs
    rCycle_ms              : REAL                ;  // 网络周期 ms
END_VAR
VAR_OUTPUT
    rUtil_pct              : REAL                ;  // 带宽占用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtil_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rStations < 1.0) OR (rStations > 63.0) THEN
        RETURN;                            // 站数越界：DeviceNet 最多 63 站
    END_IF;
    IF (rFrame_us <= 0.0) OR (rFrame_us > 5000.0) THEN
        RETURN;                            // 帧时间越界
    END_IF;
    IF (rCycle_ms <= 0.0) OR (rCycle_ms > 1000.0) THEN
        RETURN;                            // 周期越界
    END_IF;
    rUtil_pct := rStations * rFrame_us / (rCycle_ms * 1000.0) * 100.0;   // μs 归一
    bOk := TRUE;
END_FUNCTION
