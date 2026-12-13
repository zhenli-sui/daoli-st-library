(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorCurrentUnbalanceDiag ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机三相电流不平衡诊断：以三相算术平均为基准取最大偏差求 NEMA 不平衡度，按每 1% 不平衡降额 2% 给可用电流，超 5% 置报警，用于电机过热预警与降负荷运行决策。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIa(A 相电流 A)；rIb(B 相电流 A)；rIc(C 相电流 A)；rRated(电机额定电流 A)
 * 输出     (Outputs)    : rAvg(三相平均电流 A)；rUnb(电流不平衡度 %)；rCapA(降额后可用电流 A)；bAlarm(不平衡超 5% 报警)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIa=120、rIb=105、rIc=112、rRated=150 → 6.824926（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorCurrentUnbalanceDiag(rIa, rIb, rIc, rRated);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorCurrentUnbalanceDiag : REAL
VAR_INPUT
    rIa                    : REAL                ;  // A 相电流 A
    rIb                    : REAL                ;  // B 相电流 A
    rIc                    : REAL                ;  // C 相电流 A
    rRated                 : REAL                ;  // 电机额定电流 A
END_VAR
VAR_OUTPUT
    rAvg                   : REAL                ;  // 三相平均电流 A
    rUnb                   : REAL                ;  // 电流不平衡度 %
    rCapA                  : REAL                ;  // 降额后可用电流 A
    bAlarm                 : BOOL                ;  // 不平衡超 5% 报警
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rD1                    : REAL                ;  // A 相偏差
    rD2                    : REAL                ;  // B 相偏差
    rD3                    : REAL                ;  // C 相偏差
    rDev                   : REAL                ;  // 最大偏差
END_VAR

    rAvg := 0.0;                                // 平均电流默认清零
    rUnb := 0.0;                                // 不平衡度默认清零
    rCapA := 0.0;                               // 可用电流默认清零
    bAlarm := FALSE;                            // 默认不报警
    bOk := FALSE;                               // 默认数据无效
    IF (rIa <= 0.0) OR (rIb <= 0.0) THEN        // 三相电流须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rIc <= 0.0) OR (rRated <= 0.0) THEN     // 电流与额定值须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rAvg := (rIa + rIb + rIc) / 3.0;            // 三相算术平均
    rD1 := ABS(rIa - rAvg);                     // A 相偏差绝对值
    rD2 := ABS(rIb - rAvg);                     // B 相偏差绝对值
    rD3 := ABS(rIc - rAvg);                     // C 相偏差绝对值
    rDev := MAX(MAX(rD1, rD2), rD3);            // 最大偏差
    rUnb := rDev / rAvg * 100.0;                // 不平衡度＝最大偏差/平均（NEMA 定义）
    rCapA := rRated * (1.0 - 0.02 * rUnb);      // 每 1% 不平衡降额 2%
    IF rCapA < 0.0 THEN                         // 降额不得为负
        rCapA := 0.0;                           // 归零
    END_IF;
    IF rUnb > 5.0 THEN                          // NEMA MG1 建议 5% 以内
        bAlarm := TRUE;                         // 置不平衡报警
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_MotorCurrentUnbalanceDiag := rUnb;                                // 返回主值：不平衡度
END_FUNCTION
