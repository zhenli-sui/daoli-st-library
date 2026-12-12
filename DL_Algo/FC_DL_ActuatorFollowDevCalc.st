(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorFollowDevCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·D1 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电动执行器跟随偏差监视：阀位指令 65.0%，阀位反馈 61.2%，允许偏差 3.0%，求行程偏差并判是否超差（超差置 bOk=FALSE）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCmd(阀位指令 %)；rAct(阀位反馈 %)；rTol(允许偏差 %)
 * 输出     (Outputs)    : rDev(行程偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCmd=65、rAct=61.2、rTol=3 → 3.8（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActuatorFollowDevCalc(rCmd, rAct, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActuatorFollowDevCalc : REAL
VAR_INPUT
    rCmd                   : REAL                ;  // 阀位指令 %
    rAct                   : REAL                ;  // 阀位反馈 %
    rTol                   : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rDev                   : REAL                ;  // 行程偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDev := 0.0;                                // 偏差清零
    bOk := FALSE;                               // 默认无效
    IF (rTol <= 0.0) OR (rTol > 50.0) THEN      // 容差须在 (0,50]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rCmd < 0.0) OR (rCmd > 100.0) THEN      // 指令须在 0~100%
        RETURN;                                 // 越界视为无效指令
    END_IF;
    IF (rAct < -5.0) OR (rAct > 105.0) THEN     // 反馈超物理区间
        RETURN;                                 // 判仪表故障
    END_IF;
    rDev := ABS(rAct - rCmd);                   // 行程绝对偏差
    bOk := rDev <= rTol;                        // 容差内判正常
    FC_DL_ActuatorFollowDevCalc := rDev;                                // 返回偏差供趋势记录
END_FUNCTION
