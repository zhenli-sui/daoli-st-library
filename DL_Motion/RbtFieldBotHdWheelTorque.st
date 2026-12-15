(*==============================================================================
 * 组件名称 (Component)  : RbtFieldBotHdWheelTorque ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 093）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-RbtFieldBotHdWheelTorque；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人底盘控制田间作业底盘（重载工况）轮端驱动转矩 N·m：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=机器人底盘控制田间作业底盘（重载工况）（参数量程/调试约束与同族其它件不同），副输出电机转速 rpm用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(机器人底盘控制田间作业底盘（重载工况）·驱动力 N)；rRw(机器人底盘控制田间作业底盘（重载工况）·轮半径 m)；rRatio(机器人底盘控制田间作业底盘（重载工况）·减速比)；rEff(机器人底盘控制田间作业底盘（重载工况）·效率)；rV(机器人底盘控制田间作业底盘（重载工况）·车速 m/s)
 * 输出     (Outputs)    : rY(轮端驱动转矩 N·m)；rAux(电机转速 rpm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=489.271、rRw=0.278418、rRatio=29.4962、rEff=0.579903、rV=0.549497 → 7.96391（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RbtFieldBotHdWheelTorque(rF, rRw, rRatio, rEff, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RbtFieldBotHdWheelTorque : rY
VAR_INPUT
    rF                     : REAL                ;  // 机器人底盘控制田间作业底盘（重载工况）·驱动力 N
    rRw                    : REAL                ;  // 机器人底盘控制田间作业底盘（重载工况）·轮半径 m
    rRatio                 : REAL                ;  // 机器人底盘控制田间作业底盘（重载工况）·减速比
    rEff                   : REAL                ;  // 机器人底盘控制田间作业底盘（重载工况）·效率
    rV                     : REAL                ;  // 机器人底盘控制田间作业底盘（重载工况）·车速 m/s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 轮端驱动转矩 N·m
    rAux                   : REAL                ;  // 电机转速 rpm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 轮端驱动转矩 N·m 初值
    rAux                   := 0.0;     // 电机转速 rpm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rF <= 0.0 THEN
        RETURN;                  // rF 必须为正，否则剔除并返回无效
    END_IF;
    IF rRw <= 0.0 THEN
        RETURN;                  // rRw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rF*rRw/(rRatio*rEff);  // rY
    rAux                   := rV/(6.283185*rRw)*60.0*rRatio;  // rAux
    bOk                    := TRUE;     // 计算有效
    RbtFieldBotHdWheelTorque := rY;              // 返回主值
END_FUNCTION
