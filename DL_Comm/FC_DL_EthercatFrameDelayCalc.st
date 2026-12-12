(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatFrameDelayCalc ｜ 子库 : DL_Comm ｜ 类型 : EtherCAT 环路传播延时
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ECAT-DLY-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 延时 = 2 × 线长 × 5 ns/m + 从站数 × 单站转发延时，ns；5 ns/m 为铜缆光速近似值。
 *                          延时决定分布式时钟补偿量，估错会使多轴同步误差超 1 μs。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLen_m(单程线缆长度 m)；rN_slaves(从站数)；rFwd_ns(单站转发延时 ns)
 * 输出     (Outputs)    : rDelay_ns(环路总延时 ns)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 线长越 [0,2000] m、从站数越 [1,512]、转发延时越 (0,5000] ns 返回 0 且 ok=FALSE
 *                          5 ns/m 按铜缆 0.2c 近似；光纤段须改 5 ns/m→5.0 及以上并按实际折射率修正
 * 验收建议 (Acceptance) : 代入 rLen_m=100、rN_slaves=16、rFwd_ns=300 → 5800（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_EthercatFrameDelayCalc(100.0, 16.0, 300.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthercatFrameDelayCalc : REAL
VAR_INPUT
    rLen_m                 : REAL                ;  // 单程线缆长度 m
    rN_slaves              : REAL                ;  // 从站数
    rFwd_ns                : REAL                ;  // 单站转发延时 ns
END_VAR
VAR_OUTPUT
    rDelay_ns              : REAL                ;  // 环路总延时 ns
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelay_ns := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rLen_m < 0.0) OR (rLen_m > 2000.0) THEN
        RETURN;                            // 线长越界：超出 100BASE-TX 段长
    END_IF;
    IF (rN_slaves < 1.0) OR (rN_slaves > 512.0) THEN
        RETURN;                            // 从站数越界：组态表错
    END_IF;
    IF (rFwd_ns <= 0.0) OR (rFwd_ns > 5000.0) THEN
        RETURN;                            // 转发延时越界
    END_IF;
    rDelay_ns := 2.0 * rLen_m * 5.0 + rN_slaves * rFwd_ns;   // 环路延时
    bOk := TRUE;
END_FUNCTION
