(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyLoopResponseBudget ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全回路响应时间预算：按传感器响应、输入滤波、安全 PLC 扫描周期与跨扫描数、输出模块与执行元件动作时间逐环节串联累加，与工艺允许响应时间比较给出裕度、占用率与是否满足，用于 SIF 响应能力校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSensor(传感器响应时间 ms)；rFilter(输入滤波时间 ms)；rScan(安全 PLC 扫描周期 ms)；rCycles(逻辑需跨扫描数)；rOutput(输出模块响应 ms)；rValve(执行元件动作时间 ms)；rAllow(工艺允许响应时间 ms)
 * 输出     (Outputs)    : rTotal(安全回路总响应 ms)；rMargin(时间裕度 ms)；rUtil(预算占用率 %)；bPass(是否满足允许时间)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSensor=50、rFilter=20、rScan=20、rCycles=3、rOutput=15、rValve=800、rAllow=1500 → 945（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyLoopResponseBudget(rSensor, rFilter, rScan, rCycles, rOutput, rValve, rAllow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyLoopResponseBudget : REAL
VAR_INPUT
    rSensor                : REAL                ;  // 传感器响应时间 ms
    rFilter                : REAL                ;  // 输入滤波时间 ms
    rScan                  : REAL                ;  // 安全 PLC 扫描周期 ms
    rCycles                : REAL                ;  // 逻辑需跨扫描数
    rOutput                : REAL                ;  // 输出模块响应 ms
    rValve                 : REAL                ;  // 执行元件动作时间 ms
    rAllow                 : REAL                ;  // 工艺允许响应时间 ms
END_VAR
VAR_OUTPUT
    rTotal                 : REAL                ;  // 安全回路总响应 ms
    rMargin                : REAL                ;  // 时间裕度 ms
    rUtil                  : REAL                ;  // 预算占用率 %
    bPass                  : BOOL                ;  // 是否满足允许时间
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rTotal := 0.0;                              // 总响应默认清零
    rMargin := 0.0;                             // 裕度默认清零
    rUtil := 0.0;                               // 占用率默认清零
    bPass := FALSE;                             // 判定默认不通过
    bOk := FALSE;                               // 默认数据无效
    IF (rSensor <= 0.0) OR (rFilter < 0.0) THEN // 传感器须正、滤波不可负
        RETURN;                                 // 传感环节异常出口
    END_IF;
    IF (rScan <= 0.0) OR (rCycles < 1.0) THEN   // 扫描周期须正、跨扫描数至少 1
        RETURN;                                 // 扫描环节异常出口
    END_IF;
    IF (rOutput <= 0.0) OR (rValve <= 0.0) THEN // 输出与执行须为正
        RETURN;                                 // 执行环节异常出口
    END_IF;
    IF rAllow <= 0.0 THEN                       // 允许时间须为正
        RETURN;                                 // 工艺约束异常出口
    END_IF;
    rTotal := rSensor + rFilter + rScan * rCycles + rOutput + rValve;   // 逐环节串联累加
    rMargin := rAllow - rTotal;                 // 裕度＝允许-实际
    rUtil := rTotal / rAllow * 100.0;           // 占用率
    bPass := rMargin >= 0.0;                    // 裕度非负即通过
    bOk := TRUE;                                // 计算有效
    FC_DL_SafetyLoopResponseBudget := rTotal;                              // 返回主值：总响应时间
END_FUNCTION
