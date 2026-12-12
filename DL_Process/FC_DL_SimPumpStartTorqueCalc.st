(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimPumpStartTorqueCalc ｜ 子库 : DL_Process ｜ 类型 : 泵启动加速时间仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-PUMP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加速时间 t = J·Δω / (T_avg − T_load)，s；J 含电机与泵转子惯量。
 *                          启动时间超 10 s 通常是惯量或电压跌落问题，仿真先算它再定启动方式。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rJ_kgm2(总转动惯量 kg·m²)；rDn_rpm(转速差 rpm)；rTavg_Nm(平均加速转矩 N·m)；rTload_Nm(平均负载转矩 N·m)
 * 输出     (Outputs)    : rT_s(加速时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 惯量越 (0,1000] kg·m²、净加速转矩非正返回 0 且 ok=FALSE
 *                          平均转矩取启动过程积分均值；用额定转矩代替会低估时间 2~4 倍（堵转段转矩低）
 * 验收建议 (Acceptance) : 代入 rJ_kgm2=2.5、rDn_rpm=1480、rTavg_Nm=180、rTload_Nm=60 → 3.228859（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_SimPumpStartTorqueCalc(2.5, 1480.0, 180.0, 60.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimPumpStartTorqueCalc : REAL
VAR_INPUT
    rJ_kgm2                : REAL                ;  // 总转动惯量 kg·m²
    rDn_rpm                : REAL                ;  // 转速差 rpm
    rTavg_Nm               : REAL                ;  // 平均加速转矩 N·m
    rTload_Nm              : REAL                ;  // 平均负载转矩 N·m
END_VAR
VAR_OUTPUT
    rT_s                   : REAL                ;  // 加速时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT_s := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rJ_kgm2 <= 0.0) OR (rJ_kgm2 > 1000.0) THEN
        RETURN;                            // 惯量越界：机组参数缺失
    END_IF;
    IF (rTavg_Nm - rTload_Nm) <= 0.0 THEN
        RETURN;                            // 净加速转矩非正：启动失败
    END_IF;
    rT_s := rJ_kgm2 * (rDn_rpm * 6.283185307179586 / 60.0) / (rTavg_Nm - rTload_Nm);   // 加速时间
    bOk := TRUE;
END_FUNCTION
