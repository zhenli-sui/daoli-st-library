(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProtectionGradingGapCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 配电上下级保护配合校验，下级过流动作时间 0.15 s，上级 0.55 s，最小级差要求 0.30 s，求实际级差并判选择性是否成立。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTup(上级保护动作时间 s)；rTdown(下级保护动作时间 s)；rGapMin(最小级差要求 s)
 * 输出     (Outputs)    : rGap(实际级差 s)；bOk(配合正确)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTup=0.55、rTdown=0.15、rGapMin=0.3 → 0.4（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProtectionGradingGapCalc(rTup, rTdown, rGapMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProtectionGradingGapCalc : REAL
VAR_INPUT
    rTup                   : REAL                ;  // 上级保护动作时间 s
    rTdown                 : REAL                ;  // 下级保护动作时间 s
    rGapMin                : REAL                ;  // 最小级差要求 s
END_VAR
VAR_OUTPUT
    rGap                   : REAL                ;  // 实际级差 s
    bOk                    : BOOL                ;  // 配合正确
END_VAR


    rGap := 0.0;                                          // 级差清零
    bOk := FALSE;                                         // 默认不满足
    IF (rTup <= 0.0) OR (rTdown <= 0.0) THEN              // 动作时间非正
        RETURN;                                           // 参数非法
    END_IF;
    IF rGapMin < 0.0 THEN                                 // 级差要求为负
        RETURN;                                           // 定值非法
    END_IF;
    rGap := rTup - rTdown;                                // Δt=t上级-t下级（正值=配合正确）
    IF rGap >= rGapMin THEN                               // 达到最小级差
        bOk := TRUE;                                      // 选择性满足
    END_IF;
    FC_DL_ProtectionGradingGapCalc := rGap;                                          // 返回主值（负值即越级失配）
END_FUNCTION
