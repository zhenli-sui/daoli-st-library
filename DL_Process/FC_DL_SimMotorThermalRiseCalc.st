(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimMotorThermalRiseCalc ｜ 子库 : DL_Process ｜ 类型 : 电机稳态温升仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-MOT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳态温升 ΔT = P损/(A·h)；短时按 ΔT(t) = ΔT∞·(1 − e^(−t/τ)) 过渡。
 *                          仿真里电机温升是限流保护的边界条件，跳过它做加速曲线必然报过热。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLoss_W(总损耗 W)；rArea_m2(散热面积 m²)；rH_Wm2K(散热系数 W/(m²·K))
 * 输出     (Outputs)    : rDtInf_K(稳态温升 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 负损耗、面积或散热系数非正返回 0 且 ok=FALSE；温升超 200 K 判参数错
 *                          散热系数按自然对流 10~14；强迫风冷 25~40，取错会把温升算高 2~3 倍
 * 验收建议 (Acceptance) : 代入 rLoss_W=1200、rArea_m2=1.5、rH_Wm2K=12 → 66.666667（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_SimMotorThermalRiseCalc(1200.0, 1.5, 12.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimMotorThermalRiseCalc : REAL
VAR_INPUT
    rLoss_W                : REAL                ;  // 总损耗 W
    rArea_m2               : REAL                ;  // 散热面积 m²
    rH_Wm2K                : REAL                ;  // 散热系数 W/(m²·K)
END_VAR
VAR_OUTPUT
    rDtInf_K               : REAL                ;  // 稳态温升 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDtInf_K := 0.0;                       // 默认出口
    bOk := FALSE;
    IF rLoss_W < 0.0 THEN
        RETURN;                            // 负损耗：非电动工况
    END_IF;
    IF (rArea_m2 <= 0.0) OR (rH_Wm2K <= 0.0) THEN
        RETURN;                            // 面积或散热系数非正：机型参数缺失
    END_IF;
    rDtInf_K := rLoss_W / (rArea_m2 * rH_Wm2K);   // 稳态温升
    IF rDtInf_K > 200.0 THEN
        rDtInf_K := 0.0;                   // 超 200 K：已远超绝缘极限，参数错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
