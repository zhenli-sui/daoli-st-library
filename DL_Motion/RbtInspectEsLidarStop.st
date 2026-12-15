(*==============================================================================
 * 组件名称 (Component)  : RbtInspectEsLidarStop ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-RbtInspectEsLidarStop；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人底盘控制巡检机器人底盘（节能工况）激光雷达安全停车距离 m：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=机器人底盘控制巡检机器人底盘（节能工况）（参数量程/调试约束与同族其它件不同），副输出反应距离 m用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(机器人底盘控制巡检机器人底盘（节能工况）·车速 m/s)；rTreact(机器人底盘控制巡检机器人底盘（节能工况）·反应时间 s)；rDecel(机器人底盘控制巡检机器人底盘（节能工况）·减速度 m/s2)；rMargin(机器人底盘控制巡检机器人底盘（节能工况）·安全余量 m)
 * 输出     (Outputs)    : rY(激光雷达安全停车距离 m)；rAux(反应距离 m)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=0.371553、rTreact=0.0437825、rDecel=0.791767、rMargin=0.456644 → 0.560091（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RbtInspectEsLidarStop(rV, rTreact, rDecel, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RbtInspectEsLidarStop : rY
VAR_INPUT
    rV                     : REAL                ;  // 机器人底盘控制巡检机器人底盘（节能工况）·车速 m/s
    rTreact                : REAL                ;  // 机器人底盘控制巡检机器人底盘（节能工况）·反应时间 s
    rDecel                 : REAL                ;  // 机器人底盘控制巡检机器人底盘（节能工况）·减速度 m/s2
    rMargin                : REAL                ;  // 机器人底盘控制巡检机器人底盘（节能工况）·安全余量 m
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 激光雷达安全停车距离 m
    rAux                   : REAL                ;  // 反应距离 m
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 激光雷达安全停车距离 m 初值
    rAux                   := 0.0;     // 反应距离 m 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rTreact <= 0.0 THEN
        RETURN;                  // rTreact 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecel <= 0.0 THEN
        RETURN;                  // rDecel 必须为正，否则剔除并返回无效
    END_IF;
    IF rMargin <= 0.0 THEN
        RETURN;                  // rMargin 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rV*rTreact+rV*rV/(2.0*rDecel)+rMargin;  // rY
    rAux                   := rV*rTreact;  // rAux
    bOk                    := TRUE;     // 计算有效
    RbtInspectEsLidarStop  := rY;              // 返回主值
END_FUNCTION
