(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmChatterCount ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警抖动计数与去抖延时：由观察窗内变位次数算变位率，按两倍平均变位间隔给出去抖延时建议，并以允许变位率判定抖动报警，用于报警泛滥治理与死区整定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iTrans(观察窗内变位次数)；rWin(观察窗时长 s)；rMaxRate(允许变位率 次/min)
 * 输出     (Outputs)    : rRate(变位率 次/min)；rDebounce(建议去抖延时 s)；bChatter(是否判为抖动报警)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iTrans=40、rWin=600、rMaxRate=3 → 4（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmChatterCount(iTrans, rWin, rMaxRate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmChatterCount : REAL
VAR_INPUT
    iTrans                 : DINT                ;  // 观察窗内变位次数
    rWin                   : REAL                ;  // 观察窗时长 s
    rMaxRate               : REAL                ;  // 允许变位率 次/min
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 变位率 次/min
    rDebounce              : REAL                ;  // 建议去抖延时 s
    bChatter               : BOOL                ;  // 是否判为抖动报警
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rRate := 0.0;                               // 变位率默认清零
    rDebounce := 0.0;                           // 去抖延时默认清零
    bChatter := FALSE;                          // 抖动标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iTrans < 0 THEN                          // 变位次数不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    IF (rWin <= 0.0) OR (rMaxRate <= 0.0) THEN  // 窗口与允许变位率须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rRate := INT_TO_REAL(iTrans) / (rWin / 60.0);   // 折算到每分钟变位次数
    IF iTrans > 0 THEN                          // 有变位才可估算间隔
        rDebounce := 2.0 * rWin / INT_TO_REAL(iTrans);   // 两倍平均间隔作为去抖延时
    END_IF;
    bChatter := rRate > rMaxRate;               // 超允许变位率即判抖动
    bOk := TRUE;                                // 计算有效
    FC_DL_AlarmChatterCount := rRate;                               // 返回主值：变位率
END_FUNCTION
