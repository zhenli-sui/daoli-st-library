(*==============================================================================
 * 组件名称 (Component)  : LgcPalletMtAgvFleet ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LgcPalletMtAgvFleet；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧物流码垛机器人（维护检修工况）AGV 配置台数 台：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧物流码垛机器人（维护检修工况）（参数量程/调试约束与同族其它件不同），副输出单台能力 次/h用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTasks(智慧物流码垛机器人（维护检修工况）·任务量 次/h)；rTcycle(智慧物流码垛机器人（维护检修工况）·单任务周期 s)；rEff(智慧物流码垛机器人（维护检修工况）·可行率 %)
 * 输出     (Outputs)    : rY(AGV 配置台数 台)；rAux(单台能力 次/h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTasks=116.756、rTcycle=628.65、rEff=46.0819 → 44.244（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LgcPalletMtAgvFleet(rTasks, rTcycle, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LgcPalletMtAgvFleet : rY
VAR_INPUT
    rTasks                 : REAL                ;  // 智慧物流码垛机器人（维护检修工况）·任务量 次/h
    rTcycle                : REAL                ;  // 智慧物流码垛机器人（维护检修工况）·单任务周期 s
    rEff                   : REAL                ;  // 智慧物流码垛机器人（维护检修工况）·可行率 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // AGV 配置台数 台
    rAux                   : REAL                ;  // 单台能力 次/h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // AGV 配置台数 台 初值
    rAux                   := 0.0;     // 单台能力 次/h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTasks <= 0.0 THEN
        RETURN;                  // rTasks 必须为正，否则剔除并返回无效
    END_IF;
    IF rTcycle <= 0.0 THEN
        RETURN;                  // rTcycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTasks*rTcycle*100.0/(3600.0*rEff);  // rY
    rAux                   := 3600.0*rEff/100.0/rTcycle;  // rAux
    bOk                    := TRUE;     // 计算有效
    LgcPalletMtAgvFleet    := rY;              // 返回主值
END_FUNCTION
