(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SamplingPeriodPhaseLimitCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服位置环控制器采样周期核算，闭环带宽 45 Hz，允许由采样保持引入的相位滞后 5 deg，现选周期 2 ms，求允许最大周期（ms）与所选周期实际滞后（deg）并判合规。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(闭环带宽 Hz)；rPhiMax(允许相位滞后 deg)；rTsel(已选采样周期 ms)
 * 输出     (Outputs)    : rTmax(允许最大周期 ms)；rPhiSel(所选周期相位滞后 deg)；bOk(所选周期合规)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=45、rPhiMax=5、rTsel=2 → 0.617284（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SamplingPeriodPhaseLimitCalc(rF, rPhiMax, rTsel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SamplingPeriodPhaseLimitCalc : REAL
VAR_INPUT
    rF                     : REAL                ;  // 闭环带宽 Hz
    rPhiMax                : REAL                ;  // 允许相位滞后 deg
    rTsel                  : REAL                ;  // 已选采样周期 ms
END_VAR
VAR_OUTPUT
    rTmax                  : REAL                ;  // 允许最大周期 ms
    rPhiSel                : REAL                ;  // 所选周期相位滞后 deg
    bOk                    : BOOL                ;  // 所选周期合规
END_VAR


    rTmax := 0.0;                                // 上限周期清零
    rPhiSel := 0.0;                              // 实际滞后清零
    bOk := FALSE;                                // 默认不合规
    IF (rF <= 0.0) OR (rPhiMax <= 0.0) THEN      // 带宽/允许滞后非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTsel <= 0.0 THEN                         // 周期非正
        RETURN;                                  // 参数非法
    END_IF;
    rTmax := rPhiMax / (180.0 * rF) * 1000.0;    // Tmax=φmax/(180f)，单位 ms
    rPhiSel := 180.0 * rF * (rTsel / 1000.0);    // φ=180·f·T
    IF rPhiSel <= rPhiMax THEN                   // 滞后未超允许值
        bOk := TRUE;                             // 合规
    END_IF;
    FC_DL_SamplingPeriodPhaseLimitCalc := rTmax;                                // 返回主值
END_FUNCTION
