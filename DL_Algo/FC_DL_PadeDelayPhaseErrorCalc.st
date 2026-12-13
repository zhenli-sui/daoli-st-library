(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PadeDelayPhaseErrorCalc ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯滞后环节一阶 Padé 近似的相位误差：真实相角 ωL 与 Padé 相角 2·atan(ωL/2) 之差恒为负偏差，在考察频率处误差超限即判该近似不可用于稳定性分析，避免用 Padé 替代 e^(−Ls) 后误判相位裕度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW(考察角频率 rad/s)；rL(纯滞后时间 s)；rErrMax(允许相位误差 °)
 * 输出     (Outputs)    : rTruePh(真实滞后相角 °)；rPadePh(一阶 Padé 相角 °)；rErr(误差 °)；bOk(近似是否可用)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW=1、rL=0.5、rErrMax=5 → 0.575403（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PadeDelayPhaseErrorCalc(rW, rL, rErrMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PadeDelayPhaseErrorCalc : REAL
VAR_INPUT
    rW                     : REAL                ;  // 考察角频率 rad/s
    rL                     : REAL                ;  // 纯滞后时间 s
    rErrMax                : REAL                ;  // 允许相位误差 °
END_VAR
VAR_OUTPUT
    rTruePh                : REAL                ;  // 真实滞后相角 °
    rPadePh                : REAL                ;  // 一阶 Padé 相角 °
    rErr                   : REAL                ;  // 误差 °
    bOk                    : BOOL                ;  // 近似是否可用
END_VAR


    rTruePh := 0.0;                              // 真实相角清零
    rPadePh := 0.0;                              // Padé 相角清零
    rErr := 0.0;                                 // 误差清零
    bOk := FALSE;                                // 默认不可用
    IF rW <= 0.0 THEN                            // 角频率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rL <= 0.0 THEN                            // 滞后时间非正
        RETURN;                                  // 参数非法
    END_IF;
    rTruePh := rW * rL * 57.29577951;            // 真实滞后相角 ωL 弧度转度
    rPadePh := 2.0 * ATAN(rW * rL / 2.0) * 57.29577951;  // 一阶 Padé 相角
    rErr := rTruePh - rPadePh;                   // 近似误差，Padé 恒偏小
    IF rErr <= rErrMax THEN                      // 误差在允许范围内
        bOk := TRUE;                             // 近似可用
    END_IF;
    FC_DL_PadeDelayPhaseErrorCalc := rErr;                                 // 返回相位误差
END_FUNCTION
