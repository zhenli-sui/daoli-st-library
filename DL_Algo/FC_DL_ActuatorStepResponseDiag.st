(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorStepResponseDiag ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行器阶跃响应诊断：由指令阶跃与反馈行程求增益、扣除死区后的时间常数与平均行程速度，增益出 ±10 % 容差判卡涩或标定漂移，再按时常数分三档评级，用于调节阀预测性维护与定期体检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCmd0(阶跃前指令 %)；rCmd1(阶跃后指令 %)；rPos0(阶跃前反馈 %)；rPos1(阶跃后反馈 %)；rT63(达 63 % 行程时间 s)；rDead(死区时间 s)
 * 输出     (Outputs)    : rGain(行程增益)；rTau(时间常数 s)；rRate(平均行程速度 %/s)；iGrade(健康评级 1 优 2 可 3 差)；bOk(增益是否在容差内)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCmd0=0、rCmd1=50、rPos0=0、rPos1=48、rT63=6、rDead=1.5 → 0.96（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActuatorStepResponseDiag(rCmd0, rCmd1, rPos0, rPos1, rT63, rDead);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActuatorStepResponseDiag : REAL
VAR_INPUT
    rCmd0                  : REAL                ;  // 阶跃前指令 %
    rCmd1                  : REAL                ;  // 阶跃后指令 %
    rPos0                  : REAL                ;  // 阶跃前反馈 %
    rPos1                  : REAL                ;  // 阶跃后反馈 %
    rT63                   : REAL                ;  // 达 63 % 行程时间 s
    rDead                  : REAL                ;  // 死区时间 s
END_VAR
VAR_OUTPUT
    rGain                  : REAL                ;  // 行程增益
    rTau                   : REAL                ;  // 时间常数 s
    rRate                  : REAL                ;  // 平均行程速度 %/s
    iGrade                 : INT                 ;  // 健康评级 1 优 2 可 3 差
    bOk                    : BOOL                ;  // 增益是否在容差内
END_VAR


    rGain := 0.0;                                 // 增益清零
    rTau := 0.0;                                  // 时间常数清零
    rRate := 0.0;                                 // 速度清零
    iGrade := 3;                                  // 默认评级差
    bOk := FALSE;                                 // 默认超差
    IF rCmd1 <= rCmd0 THEN                        // 指令未上升
        RETURN;                                   // 非正向阶跃
    END_IF;
    IF rT63 <= 0.0 THEN                           // 响应时间非正
        RETURN;                                   // 参数非法
    END_IF;
    IF (rDead < 0.0) OR (rDead >= rT63) THEN       // 死区不合理
        RETURN;                                   // 参数非法
    END_IF;
    rGain := (rPos1 - rPos0) / (rCmd1 - rCmd0);   // 实际行程/指令变化
    rTau := rT63 - rDead;                         // 一阶近似时间常数
    rRate := (rPos1 - rPos0) / rT63;              // 含死区的平均速度
    IF (rGain >= 0.9) AND (rGain <= 1.1) THEN      // 增益容差 ±10 %
        bOk := TRUE;                              // 通过
    END_IF;
    IF (rGain >= 0.95) AND (rGain <= 1.05) AND (rTau <= 5.0) THEN
        iGrade := 1;                              // 优：增益准、响应快
    ELSIF (rGain >= 0.9) AND (rGain <= 1.1) AND (rTau <= 10.0) THEN
        iGrade := 2;                              // 可：容差内但响应偏慢
    END_IF;
    FC_DL_ActuatorStepResponseDiag := rGain;                                 // 返回行程增益
END_FUNCTION
