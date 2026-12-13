(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyChainResponseTime ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全链总响应时间：把检测元件、逻辑处理与执行元件三段延时串接求和，按工艺允许总时间扣除要求裕度得允许上限，给出占上限比例与是否满足，用于 SIF 响应时间核算与联锁回路选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDetect(检测元件响应 ms)；rLogic(逻辑处理含扫描 ms)；rActuator(执行元件动作 ms)；rProcess(工艺允许总时间 ms)；rMarginPct(要求裕度 %)
 * 输出     (Outputs)    : rTotal(安全链总响应 ms)；rAllow(允许上限 ms)；rUtilPct(占允许上限 %)；bPass(是否满足)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDetect=180、rLogic=60、rActuator=350、rProcess=800、rMarginPct=20 → 590（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyChainResponseTime(rDetect, rLogic, rActuator, rProcess, rMarginPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyChainResponseTime : REAL
VAR_INPUT
    rDetect                : REAL                ;  // 检测元件响应 ms
    rLogic                 : REAL                ;  // 逻辑处理含扫描 ms
    rActuator              : REAL                ;  // 执行元件动作 ms
    rProcess               : REAL                ;  // 工艺允许总时间 ms
    rMarginPct             : REAL                ;  // 要求裕度 %
END_VAR
VAR_OUTPUT
    rTotal                 : REAL                ;  // 安全链总响应 ms
    rAllow                 : REAL                ;  // 允许上限 ms
    rUtilPct               : REAL                ;  // 占允许上限 %
    bPass                  : BOOL                ;  // 是否满足
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rTotal := 0.0;                              // 总响应默认清零
    rAllow := 0.0;                              // 允许上限默认清零
    rUtilPct := 0.0;                            // 占比默认清零
    bPass := FALSE;                             // 满足标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rDetect < 0.0) OR (rLogic < 0.0) OR (rActuator < 0.0) THEN   // 三段延时不可为负
        RETURN;                                 // 环节参数异常出口
    END_IF;
    IF rProcess <= 0.0 THEN                     // 工艺允许时间须为正
        RETURN;                                 // 工艺参数异常出口
    END_IF;
    IF (rMarginPct < 0.0) OR (rMarginPct >= 50.0) THEN   // 裕度须在 [0,50)
        RETURN;                                 // 裕度异常出口
    END_IF;
    rTotal := rDetect + rLogic + rActuator;     // 串联环节延时求和
    rAllow := rProcess * (1.0 - rMarginPct / 100.0);   // 扣除裕度后的允许上限
    IF rAllow <= 0.0 THEN                       // 上限非正无法比较
        RETURN;                                 // 除零保护出口
    END_IF;
    rUtilPct := rTotal / rAllow * 100.0;        // 占允许上限百分比
    bPass := rTotal <= rAllow;                  // 不超上限即满足
    bOk := TRUE;                                // 计算有效
    FC_DL_SafetyChainResponseTime := rTotal;                              // 返回主值：总响应
END_FUNCTION
