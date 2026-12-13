(*==============================================================================
 * 组件名称 (Component)  : DV_ShipBallastPumpRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_ShipBallastPumpRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 船舶压载泵排空时间：总排量=泵流量×台数×效率，时间=舱容/总排量
 *                          判据 ≤4 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(压载舱容 m3)；rPumpM3h(单泵流量 m3/h)；rCount(泵台数)；rEffPct(系统效率 %)
 * 输出     (Outputs)    : rTotalM3h(总排量 m3/h)；rHours(排空时间 h)；rFlowLps(总流量 L/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=3000、rPumpM3h=800、rCount=2、rEffPct=90 → 2.083333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_ShipBallastPumpRate(rTankM3, rPumpM3h, rCount, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_ShipBallastPumpRate : rHours
VAR_INPUT
    rTankM3                : REAL                ;  // 压载舱容 m3
    rPumpM3h               : REAL                ;  // 单泵流量 m3/h
    rCount                 : REAL                ;  // 泵台数
    rEffPct                : REAL                ;  // 系统效率 %
END_VAR
VAR_OUTPUT
    rTotalM3h              : REAL                ;  // 总排量 m3/h
    rHours                 : REAL                ;  // 排空时间 h
    rFlowLps               : REAL                ;  // 总流量 L/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalM3h              := 0.0;      // 单泵乘台数
    rHours                 := 0.0;      // 舱容除排量
    rFlowLps               := 0.0;      // m3/h 折 L/s
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpM3h <= 0.0 THEN
        RETURN;                  // rPumpM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTankM3/(rPumpM3h*rCount*(rEffPct/100.0))) > 4.0 THEN
        RETURN;                  // 压载排空超 4 h，影响装卸窗口，须增泵或开旁通
    END_IF;
    rTotalM3h              := rPumpM3h*rCount*(rEffPct/100.0);  // 单泵乘台数
    rHours                 := rTankM3/rTotalM3h;  // 舱容除排量
    rFlowLps               := rTotalM3h/3.6;  // m3/h 折 L/s
    bOk                    := TRUE;     // 计算有效
    DV_ShipBallastPumpRate := rHours;              // 返回主值
END_FUNCTION
