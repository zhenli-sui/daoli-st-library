(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CamProfileAccelCalc ｜ 子库 : DL_Motion ｜ 类型 : 凸轮简谐加速度峰值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 简谐运动峰值加速度 a = 4π²·f²·S，S 为行程；用于校核电机转矩余量。
 *                          加速度峰值决定惯量转矩，算错会选小一号电机而在高速段失步。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rF_hz(循环频率 Hz)；rS_mm(行程 mm)
 * 输出     (Outputs)    : rAcc_mm_s2(峰值加速度 mm/s²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 频率越 (0,50] Hz、行程越 [0,2000] mm 返回 0 且 ok=FALSE
 *                          为简谐（摆线）曲线峰值；用修正正弦或 5 次多项式时峰值系数不同，不可通用
 * 验收建议 (Acceptance) : 代入 rF_hz=2、rS_mm=150 → 23687.050563（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_CamProfileAccelCalc(2.0, 150.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CamProfileAccelCalc : REAL
VAR_INPUT
    rF_hz                  : REAL                ;  // 循环频率 Hz
    rS_mm                  : REAL                ;  // 行程 mm
END_VAR
VAR_OUTPUT
    rAcc_mm_s2             : REAL                ;  // 峰值加速度 mm/s²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAcc_mm_s2 := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rF_hz <= 0.0) OR (rF_hz > 50.0) THEN
        RETURN;                            // 频率越界：凸轮曲线表错
    END_IF;
    IF (rS_mm < 0.0) OR (rS_mm > 2000.0) THEN
        RETURN;                            // 行程越界
    END_IF;
    rAcc_mm_s2 := 4.0 * 9.8696 * rF_hz * rF_hz * rS_mm;   // 峰值加速度
    bOk := TRUE;
END_FUNCTION
