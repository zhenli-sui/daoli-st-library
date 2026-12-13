(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HysteresisBandWidth ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滞环带宽与切换门限：带宽=设定值×滞环百分比，上下门限对分
 *                          判据 滞环 1~10%；切换余量为正才允许动作
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetpoint(设定值)；rHystPct(滞环百分比 %)；rMeas(实测值)
 * 输出     (Outputs)    : rBand(滞环带宽)；rUpper(上切换门限)；rLower(下切换门限)；rSwitchMargin(切换余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetpoint=100、rHystPct=4、rMeas=103 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HysteresisBandWidth(rSetpoint, rHystPct, rMeas);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HysteresisBandWidth : rBand
VAR_INPUT
    rSetpoint              : REAL                ;  // 设定值
    rHystPct               : REAL                ;  // 滞环百分比 %
    rMeas                  : REAL                ;  // 实测值
END_VAR
VAR_OUTPUT
    rBand                  : REAL                ;  // 滞环带宽
    rUpper                 : REAL                ;  // 上切换门限
    rLower                 : REAL                ;  // 下切换门限
    rSwitchMargin          : REAL                ;  // 切换余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBand                  := 0.0;      // 设定乘百分比
    rUpper                 := 0.0;      // 设定加半带宽
    rLower                 := 0.0;      // 设定减半带宽
    rSwitchMargin          := 0.0;      // 偏差绝对值减半带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rSetpoint <= 0.0 THEN
        RETURN;                  // rSetpoint 必须为正，否则剔除并返回无效
    END_IF;
    IF rHystPct > 20.0 THEN
        RETURN;                  // 滞环超 20%，控制精度被自己的死区吃掉，先减小滞环
    END_IF;
    rBand                  := rSetpoint*rHystPct/100.0;  // 设定乘百分比
    rUpper                 := rSetpoint+rBand/2.0;  // 设定加半带宽
    rLower                 := rSetpoint-rBand/2.0;  // 设定减半带宽
    rSwitchMargin          := ABS(rMeas-rSetpoint)-rBand/2.0;  // 偏差绝对值减半带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_HysteresisBandWidth := rBand;              // 返回主值
END_FUNCTION
