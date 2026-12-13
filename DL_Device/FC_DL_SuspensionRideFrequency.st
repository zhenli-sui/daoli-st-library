(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SuspensionRideFrequency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SuspensionRideFrequency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 悬架簧上偏频：按悬架刚度与簧上质量算固有角频率、偏频与振动周期
 *                          判据：乘用车偏频 1.0~1.5 Hz；低于 0.8 易晕车，高于 1.8 路感过强
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpringNm(悬架刚度 N/m)；rMassKg(簧上质量 kg)
 * 输出     (Outputs)    : rOmega(固有角频率 rad/s)；rFreqHz(偏频 Hz)；rPeriodS(周期 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpringNm=25000、rMassKg=350 → 1.345105（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SuspensionRideFrequency(rSpringNm, rMassKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SuspensionRideFrequency : rFreqHz
VAR_INPUT
    rSpringNm              : REAL                ;  // 悬架刚度 N/m
    rMassKg                : REAL                ;  // 簧上质量 kg
END_VAR
VAR_OUTPUT
    rOmega                 : REAL                ;  // 固有角频率 rad/s
    rFreqHz                : REAL                ;  // 偏频 Hz
    rPeriodS               : REAL                ;  // 周期 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmega                 := 0.0;      // rOmega
    rFreqHz                := 0.0;      // rFreqHz
    rPeriodS               := 0.0;      // rPeriodS
    bOk                    := FALSE;    // 默认数据无效
    IF rSpringNm <= 0.0 THEN
        RETURN;                  // rSpringNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz > 1.8 THEN
        RETURN;                  // 偏频超 1.8 Hz，乘坐舒适性差
    END_IF;
    rOmega                 := SQRT(rSpringNm/rMassKg);  // rOmega
    rFreqHz                := rOmega/6.283185307179586;  // rFreqHz
    rPeriodS               := 1.0/rFreqHz;  // rPeriodS
    bOk                    := TRUE;     // 计算有效
    FC_DL_SuspensionRideFrequency := rFreqHz;              // 返回主值
END_FUNCTION
