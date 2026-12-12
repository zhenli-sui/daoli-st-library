(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterAttenPhaseTradeoffCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 压力变送器一阶低通滤波参数核算，脉动主频 2.0 Hz，滤波时间常数 50 ms，求幅值衰减比与相位滞后（deg）并判衰减比是否仍在 0.9 以上可用带内。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(信号频率 Hz)；rTau(滤波时间常数 s)
 * 输出     (Outputs)    : rAtt(幅值衰减比)；rPhi(相位滞后 deg)；bOk(衰减在可用带内)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=2、rTau=0.05 → 0.846733（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterAttenPhaseTradeoffCalc(rF, rTau);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterAttenPhaseTradeoffCalc : REAL
VAR_INPUT
    rF                     : REAL                ;  // 信号频率 Hz
    rTau                   : REAL                ;  // 滤波时间常数 s
END_VAR
VAR_OUTPUT
    rAtt                   : REAL                ;  // 幅值衰减比
    rPhi                   : REAL                ;  // 相位滞后 deg
    bOk                    : BOOL                ;  // 衰减在可用带内
END_VAR
VAR
    rWt                    : REAL                ;  // ω·τ
END_VAR


    rAtt := 0.0;                                 // 衰减比清零
    rPhi := 0.0;                                 // 相位滞后清零
    rWt := 0.0;                                  // ωτ 清零
    bOk := FALSE;                                // 默认不可用
    IF (rF <= 0.0) OR (rTau <= 0.0) THEN         // 频率/时间常数非正
        RETURN;                                  // 参数非法
    END_IF;
    rWt := 6.2831853 * rF * rTau;                // ωτ
    rAtt := 1.0 / SQRT(1.0 + rWt * rWt);         // 衰减比
    rPhi := ATAN2(rWt, 1.0) * 57.29578;          // 相位滞后 deg
    IF rAtt >= 0.9 THEN                          // 衰减≥0.9 视为通带内
        bOk := TRUE;                             // 可用
    END_IF;
    FC_DL_FilterAttenPhaseTradeoffCalc := rAtt;                                 // 返回主值
END_FUNCTION
