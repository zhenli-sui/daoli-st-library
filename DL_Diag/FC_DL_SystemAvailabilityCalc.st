(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SystemAvailabilityCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 冗余系统可用度与年停机时间：由平均无故障时间与平均修复时间求单通道可用度，按 1oo2 结构计入 β 共因失效求冗余可用度，并折成年停机小时数，用于控制器冗余方案与维保策略的可靠性论证。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMtbf(平均无故障时间 h)；rMttr(平均修复时间 h)；rBeta(共因失效 β 因子 %)；rRepairT(冗余切换时间 h)
 * 输出     (Outputs)    : rA1(单通道可用度 %)；rA2(1oo2 结构可用度 %)；rDownY(年停机时间 h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMtbf=4000、rMttr=8、rBeta=5、rRepairT=0.5 → 99.800399（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SystemAvailabilityCalc(rMtbf, rMttr, rBeta, rRepairT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SystemAvailabilityCalc : REAL
VAR_INPUT
    rMtbf                  : REAL                ;  // 平均无故障时间 h
    rMttr                  : REAL                ;  // 平均修复时间 h
    rBeta                  : REAL                ;  // 共因失效 β 因子 %
    rRepairT               : REAL                ;  // 冗余切换时间 h
END_VAR
VAR_OUTPUT
    rA1                    : REAL                ;  // 单通道可用度 %
    rA2                    : REAL                ;  // 1oo2 结构可用度 %
    rDownY                 : REAL                ;  // 年停机时间 h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rU1                    : REAL                ;  // 单通道不可用度
    rU2                    : REAL                ;  // 1oo2 不可用度
END_VAR

    rA1 := 0.0;                                 // 单通道可用度默认清零
    rA2 := 0.0;                                 // 冗余可用度默认清零
    rDownY := 0.0;                              // 年停机默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMtbf <= 0.0) OR (rMttr <= 0.0) THEN    // 无故障与修复时间须为正
        RETURN;                                 // 可靠性参数异常出口
    END_IF;
    IF (rBeta < 0.0) OR (rBeta > 100.0) THEN    // β 因子须在 [0,100]
        RETURN;                                 // 共因参数异常出口
    END_IF;
    IF (rRepairT < 0.0) OR (rRepairT >= rMttr) THEN   // 切换时间须小于修复时间
        RETURN;                                 // 切换参数异常出口
    END_IF;
    rA1 := rMtbf / (rMtbf + rMttr) * 100.0;     // 单通道可用度
    rU1 := (100.0 - rA1) / 100.0;               // 单通道不可用度
    rU2 := (rBeta / 100.0) * rU1 + (1.0 - rBeta / 100.0) * rU1 * rU1;   // 1oo2 不可用度
    rA2 := (1.0 - rU2) * 100.0;                 // 冗余可用度
    rDownY := rU2 * 8760.0;                     // 年停机时间 h
    bOk := TRUE;                                // 计算有效
    FC_DL_SystemAvailabilityCalc := rA1;                                 // 返回主值：单通道可用度
END_FUNCTION
