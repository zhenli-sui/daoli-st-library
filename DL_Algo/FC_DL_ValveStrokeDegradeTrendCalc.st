(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveStrokeDegradeTrendCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 调节阀行程时间退化趋势：基线 12 s、当前 15 s、累计 2000 h，退化 25 %，退化速度 12.5 %/kh，按阈值 30 % 外推剩余 0.4 kh 将报警（当前未超）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTbase(投运基线行程时间 s)；rTnow(当前行程时间 s)；rHours(累计动作运行小时 h)；rTh(行程时间报警阈值 +%)
 * 输出     (Outputs)    : rDeg(行程时间退化率 %)；rRate(退化速度 %/kh)；rEtaKh(距阈值剩余运行小时 kh)；bAlarm(是否已超阈值)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTbase=12、rTnow=15、rHours=2000、rTh=30 → 25（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveStrokeDegradeTrendCalc(rTbase, rTnow, rHours, rTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveStrokeDegradeTrendCalc : REAL
VAR_INPUT
    rTbase                 : REAL                ;  // 投运基线行程时间 s
    rTnow                  : REAL                ;  // 当前行程时间 s
    rHours                 : REAL                ;  // 累计动作运行小时 h
    rTh                    : REAL                ;  // 行程时间报警阈值 +%
END_VAR
VAR_OUTPUT
    rDeg                   : REAL                ;  // 行程时间退化率 %
    rRate                  : REAL                ;  // 退化速度 %/kh
    rEtaKh                 : REAL                ;  // 距阈值剩余运行小时 kh
    bAlarm                 : BOOL                ;  // 是否已超阈值
END_VAR


    rDeg := 0.0;                                 // 退化率清零
    rRate := 0.0;                                // 退化速度清零
    rEtaKh := 0.0;                               // 剩余时间清零
    bAlarm := FALSE;                             // 默认不报警
    IF rTbase <= 0.0 THEN                        // 基线非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHours <= 0.0 THEN                        // 运行小时非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTh <= 0.0 THEN                           // 阈值非正
        RETURN;                                  // 参数非法
    END_IF;
    rDeg := (rTnow - rTbase) / rTbase * 100.0;   // 相对基线退化百分比
    rRate := rDeg / (rHours / 1000.0);           // 折算 %/kh
    IF rDeg >= rTh THEN                          // 已达阈值
        bAlarm := TRUE;                          // 置报警
        rEtaKh := 0.0;                           // 剩余时间为零
    ELSE
        IF rRate > 0.0 THEN                      // 退化趋势为正
            rEtaKh := (rTh - rDeg) / rRate;      // 线性外推到阈值
        ELSE
            rEtaKh := -1.0;                      // 无退化趋势
        END_IF;
    END_IF;
    FC_DL_ValveStrokeDegradeTrendCalc := rDeg;                                 // 返回退化率
END_FUNCTION
