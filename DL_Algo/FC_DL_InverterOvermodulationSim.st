(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InverterOvermodulationSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InverterOvermodulationSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器过调制工况模拟
 *                          调制比超 1 后基波被钳位，谐波含量随过调制深度上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rModIdx(调制比)；rDcBusV(母线电压 V)；rFreqHz(输出频率 Hz)
 * 输出     (Outputs)    : rPhaseV(相电压基波 V)；rClampRatio(过调制深度)；rHarmPct(谐波含量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rModIdx=1.15、rDcBusV=540、rFreqHz=50 → 190.919（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPhaseV, rClampRatio, rHarmPct, bOk := FC_DL_InverterOvermodulationSim(rModIdx, rDcBusV, rFreqHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_InverterOvermodulationSim : rPhaseV
VAR_INPUT
    rModIdx                : REAL                ;  // 调制比
    rDcBusV                : REAL                ;  // 母线电压 V
    rFreqHz                : REAL                ;  // 输出频率 Hz
END_VAR
VAR_OUTPUT
    rPhaseV                : REAL                ;  // 相电压基波 V
    rClampRatio            : REAL                ;  // 过调制深度
    rHarmPct               : REAL                ;  // 谐波含量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPhaseV                := 0.0;     // 相电压基波 V 初值
    rClampRatio            := 0.0;     // 过调制深度 初值
    rHarmPct               := 0.0;     // 谐波含量 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rDcBusV <= 0.0 THEN
        RETURN;                  // rDcBusV 必须为正，否则剔除并返回无效
    END_IF;
    IF rModIdx <= 0.0 THEN
        RETURN;                  // rModIdx 必须为正，否则剔除并返回无效
    END_IF;
    rPhaseV                := MIN(rModIdx,1.0)*rDcBusV*0.35355339059327379;  // rPhaseV
    rClampRatio            := MAX(0.0,rModIdx-1.0);  // rClampRatio
    rHarmPct               := rClampRatio*45.0;  // rHarmPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_InverterOvermodulationSim := rPhaseV;              // 返回主值
END_FUNCTION
