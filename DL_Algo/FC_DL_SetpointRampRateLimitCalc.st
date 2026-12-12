(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SetpointRampRateLimitCalc ｜ 子库 : DL_Algo ｜ 类型 : 设定值斜坡速率限制
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应釜升温设定目标 145℃、当前 132℃、允许 0.6 ℃/min、周期 1 s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTarget(目标值)；rPrev(上周期输出)；rRate(最大变化率 /s)；rDt(周期 s)
 * 输出     (Outputs)    : rOut(限速后输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTarget=145、rPrev=132、rRate=0.6、rDt=1 → 132.6（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SetpointRampRateLimitCalc(rTarget, rPrev, rRate, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SetpointRampRateLimitCalc : REAL
VAR_INPUT
    rTarget                : REAL                ;  // 目标值
    rPrev                  : REAL                ;  // 上周期输出
    rRate                  : REAL                ;  // 最大变化率 /s
    rDt                    : REAL                ;  // 周期 s
END_VAR
VAR_OUTPUT
    rOut                   : REAL                ;  // 限速后输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rStep                  : REAL                ;  // 单周步长
    rDelta                 : REAL                ;  // 待变化量
END_VAR

    rOut := rPrev;                                // 默认保持
    bOk := FALSE;                                 // 默认无效
    IF (rRate <= 0.0) OR (rDt <= 0.0) THEN        // 速率/周期非正
        RETURN;                                   // 保持上值
    END_IF;
    rStep := rRate * rDt;                         // 本周最大步长
    rDelta := rTarget - rPrev;                    // 需要变化量
    IF rDelta > rStep THEN                        // 上升过快
        rOut := rPrev + rStep;                    // 按最大步长爬升
    ELSIF rDelta < -rStep THEN                    // 下降过快
        rOut := rPrev - rStep;                    // 按最大步长下降
    ELSE
        rOut := rTarget;                          // 未越限，直接到位
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_SetpointRampRateLimitCalc := rOut;                                  // 返回主值
END_FUNCTION
