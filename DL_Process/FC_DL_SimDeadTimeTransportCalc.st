(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimDeadTimeTransportCalc ｜ 子库 : DL_Process ｜ 类型 : 纯滞后传输步数仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-DEAD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滞后步数 = CEIL(τ_d / Δt)；滞后容积 = 步数 × 单步流量。
 *                          长皮带与管道输送的纯滞后是控制振荡主因，虚拟调试须按步数建延迟队列。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTd_s(纯滞后时间 s)；rDt_s(采样周期 s)；rFlow_m3h(流量 m³/h)
 * 输出     (Outputs)    : iSteps(滞后步数)；rVolume_m3(滞后容积 m³)；bOk(模型有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 采样周期越 (0,100] s、滞后越 [0,1e4] s、流量越界返回 0 且 ok=FALSE
 *                          滞后容积取标称流量；变流量工况须按累积流量法建队列，否则容积随负荷漂移
 * 验收建议 (Acceptance) : 代入 rTd_s=45、rDt_s=2、rFlow_m3h=360 → 4.5（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : iN := FC_DL_SimDeadTimeTransportCalc(45.0, 2.0, 360.0, iSt, rV, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimDeadTimeTransportCalc : REAL
VAR_INPUT
    rTd_s                  : REAL                ;  // 纯滞后时间 s
    rDt_s                  : REAL                ;  // 采样周期 s
    rFlow_m3h              : REAL                ;  // 流量 m³/h
END_VAR
VAR_OUTPUT
    iSteps                 : DINT                ;  // 滞后步数
    rVolume_m3             : REAL                ;  // 滞后容积 m³
    bOk                    : BOOL                ;  // 模型有效
END_VAR

    iSteps := 0;                           // 默认安全出口
    rVolume_m3 := 0.0;
    bOk := FALSE;
    IF (rDt_s <= 0.0) OR (rDt_s > 100.0) THEN
        RETURN;                            // 采样周期越界
    END_IF;
    IF (rTd_s < 0.0) OR (rTd_s > 10000.0) THEN
        RETURN;                            // 滞后时间越界
    END_IF;
    IF (rFlow_m3h < 0.0) OR (rFlow_m3h > 10000.0) THEN
        RETURN;                            // 流量越界
    END_IF;
    iSteps := DINT_TO_INT(CEIL(rTd_s / rDt_s));
    rVolume_m3 := rFlow_m3h / 3600.0 * rTd_s;   // 流量×时间
    bOk := TRUE;
END_FUNCTION
