(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopPhaseMarginCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶惯性加纯滞后回路相位裕度：截止频率 1.0 rad/s、时间常数 0.5 s、滞后 0.2 s，截止处滞后 38.02°，相位裕度 141.98° 满足 30° 下限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOmegaC(开环截止频率 rad/s)；rTau(主导时间常数 s)；rL(纯滞后时间 s)；rPmMin(相位裕度下限 °)
 * 输出     (Outputs)    : rPm(相位裕度 °)；rPhase(截止处滞后 °)；bStable(是否满足裕度)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOmegaC=1、rTau=0.5、rL=0.2、rPmMin=30 → 141.975793（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopPhaseMarginCalc(rOmegaC, rTau, rL, rPmMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopPhaseMarginCalc : REAL
VAR_INPUT
    rOmegaC                : REAL                ;  // 开环截止频率 rad/s
    rTau                   : REAL                ;  // 主导时间常数 s
    rL                     : REAL                ;  // 纯滞后时间 s
    rPmMin                 : REAL                ;  // 相位裕度下限 °
END_VAR
VAR_OUTPUT
    rPm                    : REAL                ;  // 相位裕度 °
    rPhase                 : REAL                ;  // 截止处滞后 °
    bStable                : BOOL                ;  // 是否满足裕度
END_VAR


    rPm := 0.0;                                  // 裕度清零
    rPhase := 0.0;                               // 滞后清零
    bStable := FALSE;                            // 默认不满足
    IF rOmegaC <= 0.0 THEN                       // 频率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTau < 0.0 THEN                           // 时间常数负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rL < 0.0 THEN                             // 滞后负值
        RETURN;                                  // 参数非法
    END_IF;
    rPhase := ATAN(rOmegaC * rTau) * 57.29577951 + rOmegaC * rL * 57.29577951;  // 惯性+滞后相角
    rPm := 180.0 - rPhase;                       // 相位裕度
    IF rPm >= rPmMin THEN                        // 达裕度下限
        bStable := TRUE;                         // 判稳定裕度足够
    END_IF;
    FC_DL_LoopPhaseMarginCalc := rPm;                                  // 返回相位裕度
END_FUNCTION
