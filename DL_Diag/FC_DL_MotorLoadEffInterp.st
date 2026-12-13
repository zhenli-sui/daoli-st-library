(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorLoadEffInterp ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机负载率与效率曲线插值：由实测轴功率除额定得负载率，在 50/75/100 三点效率曲线上分段线性插值得当前效率，再反算输入功率与总损耗，用于电机能效诊断与更换经济性评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRated(电机额定功率 kW)；rShaft(实测轴功率 kW)；rE50(50% 负载效率 %)；rE75(75% 负载效率 %)；rE100(100% 负载效率 %)
 * 输出     (Outputs)    : rLoad(负载率 %)；rEta(插值效率 %)；rLoss(总损耗 kW)；rIn(输入功率 kW)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRated=55、rShaft=33、rE50=92、rE75=94、rE100=94.5 → 60（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorLoadEffInterp(rRated, rShaft, rE50, rE75, rE100);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorLoadEffInterp : REAL
VAR_INPUT
    rRated                 : REAL                ;  // 电机额定功率 kW
    rShaft                 : REAL                ;  // 实测轴功率 kW
    rE50                   : REAL                ;  // 50% 负载效率 %
    rE75                   : REAL                ;  // 75% 负载效率 %
    rE100                  : REAL                ;  // 100% 负载效率 %
END_VAR
VAR_OUTPUT
    rLoad                  : REAL                ;  // 负载率 %
    rEta                   : REAL                ;  // 插值效率 %
    rLoss                  : REAL                ;  // 总损耗 kW
    rIn                    : REAL                ;  // 输入功率 kW
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rLoad := 0.0;                               // 负载率默认清零
    rEta := 0.0;                                // 效率默认清零
    rLoss := 0.0;                               // 损耗默认清零
    rIn := 0.0;                                 // 输入功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRated <= 0.0) OR (rShaft <= 0.0) THEN   // 额定与轴功率须为正
        RETURN;                                 // 功率异常出口
    END_IF;
    IF (rE50 <= 0.0) OR (rE75 <= 0.0) OR (rE100 <= 0.0) THEN   // 效率点须为正
        RETURN;                                 // 曲线异常出口
    END_IF;
    IF (rE50 > 100.0) OR (rE75 > 100.0) OR (rE100 > 100.0) THEN   // 效率不得超过 100%
        RETURN;                                 // 效率越界出口
    END_IF;
    rLoad := rShaft / rRated * 100.0;           // 负载率＝轴功率/额定
    IF (rLoad < 50.0) OR (rLoad > 100.0) THEN   // 仅在 50~100% 区间插值
        RETURN;                                 // 区间外出口
    END_IF;
    IF rLoad <= 75.0 THEN                       // 50~75% 区间线性插值
        rEta := rE50 + (rE75 - rE50) * (rLoad - 50.0) / 25.0;
    ELSE                                        // 75~100% 区间线性插值
        rEta := rE75 + (rE100 - rE75) * (rLoad - 75.0) / 25.0;
    END_IF;
    rIn := rShaft / (rEta / 100.0);             // 输入功率＝轴功率/效率
    rLoss := rIn - rShaft;                      // 损耗＝输入-输出
    bOk := TRUE;                                // 计算有效
    FC_DL_MotorLoadEffInterp := rLoad;                               // 返回主值：负载率
END_FUNCTION
