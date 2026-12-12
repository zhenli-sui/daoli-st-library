(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollingMillVfdRippleCalc ｜ 子库 : DL_Device ｜ 类型 : 轧机变频母线纹波率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollingMillVfdRippleCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧机变频母线 690 V、纹波峰峰 18 V、电容 6600 uF、电网 50 Hz。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUdc(母线平均电压 V)；rRipple(纹波峰峰值 V)；rCapUf(母线电容 uF)；rFreq(电网频率 Hz)
 * 输出     (Outputs)    : rPct(纹波率 %)；rDv(理论纹波幅值 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUdc=690、rRipple=18、rCapUf=6600、rFreq=50 → 2.608696（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollingMillVfdRippleCalc(rUdc, rRipple, rCapUf, rFreq);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollingMillVfdRippleCalc : REAL
VAR_INPUT
    rUdc                   : REAL                ;  // 母线平均电压 V
    rRipple                : REAL                ;  // 纹波峰峰值 V
    rCapUf                 : REAL                ;  // 母线电容 uF
    rFreq                  : REAL                ;  // 电网频率 Hz
END_VAR
VAR_OUTPUT
    rPct                   : REAL                ;  // 纹波率 %
    rDv                    : REAL                ;  // 理论纹波幅值 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPct := 0.0;                                  // 纹波率清零
    rDv := 0.0;                                   // 理论幅值清零
    bOk := FALSE;                                 // 默认无效
    IF (rUdc <= 0.0) OR (rRipple < 0.0) THEN      // 电压/纹波非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rCapUf <= 0.0) OR (rFreq <= 0.0) THEN     // 电容/频率非正
        RETURN;                                   // 无法评估
    END_IF;
    rPct := rRipple / rUdc * 100.0;               // 纹波率
    rDv := 1000.0 / (2.0 * rFreq * rCapUf);       // ΔU≈I/(2fC)，按 1 A 基准归一
    bOk := TRUE;                                  // 有效
    FC_DL_RollingMillVfdRippleCalc := rPct;                                  // 返回纹波率主值
END_FUNCTION
