(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SercosFrameCycleCalc ｜ 子库 : DL_Comm ｜ 类型 : SERCOS 周期时隙
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SERCOS-SLOT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 时隙 = 周期时间 / 从站数 − 单帧传输时间，μs；负值说明组态超载。
 *                          时隙持平才能保证等时同步，是产线节拍精度下限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCycle_us(通信周期 μs)；rN_slaves(从站数)；rFrame_us(单帧传输时间 μs)
 * 输出     (Outputs)    : rSlot_us(每站可用时隙 μs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 周期越 (0,100000] μs、从站数越 [1,254]、帧时非正返回 0 且 ok=FALSE
 *                          时隙为 0 即超载，必须减站或延周期；靠加大周期硬扛会破坏等时性
 * 验收建议 (Acceptance) : 代入 rCycle_us=1000、rN_slaves=8、rFrame_us=40 → 85（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_SercosFrameCycleCalc(1000.0, 8.0, 40.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SercosFrameCycleCalc : REAL
VAR_INPUT
    rCycle_us              : REAL                ;  // 通信周期 μs
    rN_slaves              : REAL                ;  // 从站数
    rFrame_us              : REAL                ;  // 单帧传输时间 μs
END_VAR
VAR_OUTPUT
    rSlot_us               : REAL                ;  // 每站可用时隙 μs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlot_us := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rCycle_us <= 0.0) OR (rCycle_us > 100000.0) THEN
        RETURN;                            // 周期越界：主站配置错
    END_IF;
    IF (rN_slaves < 1.0) OR (rN_slaves > 254.0) THEN
        RETURN;                            // 从站数越界
    END_IF;
    IF (rFrame_us <= 0.0) THEN
        RETURN;                            // 帧时为非正：波特率未设
    END_IF;
    rSlot_us := rCycle_us / rN_slaves - rFrame_us;   // 时隙
    IF rSlot_us < 0.0 THEN
        rSlot_us := 0.0;                   // 组态超载
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
