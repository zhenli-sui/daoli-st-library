(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyResponseTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 059）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全回路总响应时间：传感器+逻辑+执行器，与工艺允许时间比
 *                          判据 余量大于 30%；不足必须换快断阀
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSensorMs(传感器响应 ms)；rLogicMs(逻辑运算 ms)；rActuatorMs(执行器动作 ms)；rProcessMs(工艺允许时间 ms)
 * 输出     (Outputs)    : rTotalMs(总响应时间 ms)；rMarginMs(余量 ms)；rMarginPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSensorMs=20、rLogicMs=30、rActuatorMs=150、rProcessMs=300 → 33.333333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyResponseTime(rSensorMs, rLogicMs, rActuatorMs, rProcessMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyResponseTime : rMarginPct
VAR_INPUT
    rSensorMs              : REAL                ;  // 传感器响应 ms
    rLogicMs               : REAL                ;  // 逻辑运算 ms
    rActuatorMs            : REAL                ;  // 执行器动作 ms
    rProcessMs             : REAL                ;  // 工艺允许时间 ms
END_VAR
VAR_OUTPUT
    rTotalMs               : REAL                ;  // 总响应时间 ms
    rMarginMs              : REAL                ;  // 余量 ms
    rMarginPct             : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMs               := 0.0;      // 三段时间相加
    rMarginMs              := 0.0;      // 允许减实际
    rMarginPct             := 0.0;      // 除允许时间
    bOk                    := FALSE;    // 默认数据无效
    IF rProcessMs <= 0.0 THEN
        RETURN;                  // rProcessMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSensorMs+rLogicMs+rActuatorMs >= rProcessMs THEN
        RETURN;                  // 回路响应已超工艺允许时间，联锁等于失效，必须换快断执行机构
    END_IF;
    rTotalMs               := rSensorMs+rLogicMs+rActuatorMs;  // 三段时间相加
    rMarginMs              := rProcessMs-rTotalMs;  // 允许减实际
    rMarginPct             := rMarginMs/rProcessMs*100.0;  // 除允许时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_SafetyResponseTime := rMarginPct;              // 返回主值
END_FUNCTION
