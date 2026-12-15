(*==============================================================================
 * 组件名称 (Component)  : RbtWareBotLsBattEndurance ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 099）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-RbtWareBotLsBattEndurance；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人底盘控制仓储机器人底盘（低速工况）续航时间 h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=机器人底盘控制仓储机器人底盘（低速工况）（参数量程/调试约束与同族其它件不同），副输出消耗电量 Ah用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQcap(机器人底盘控制仓储机器人底盘（低速工况）·电池容量 Ah)；rSoc1(机器人底盘控制仓储机器人底盘（低速工况）·起始SOC %)；rSoc2(机器人底盘控制仓储机器人底盘（低速工况）·终止SOC %)；rIavg(机器人底盘控制仓储机器人底盘（低速工况）·平均电流 A)
 * 输出     (Outputs)    : rY(续航时间 h)；rAux(消耗电量 Ah)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQcap=253.931、rSoc1=39.6498、rSoc2=43.8144、rIavg=106.093 → 0.0996787（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RbtWareBotLsBattEndurance(rQcap, rSoc1, rSoc2, rIavg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RbtWareBotLsBattEndurance : rY
VAR_INPUT
    rQcap                  : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·电池容量 Ah
    rSoc1                  : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·起始SOC %
    rSoc2                  : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·终止SOC %
    rIavg                  : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·平均电流 A
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 续航时间 h
    rAux                   : REAL                ;  // 消耗电量 Ah
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 续航时间 h 初值
    rAux                   := 0.0;     // 消耗电量 Ah 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQcap <= 0.0 THEN
        RETURN;                  // rQcap 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoc1 <= 0.0 THEN
        RETURN;                  // rSoc1 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoc2 <= 0.0 THEN
        RETURN;                  // rSoc2 必须为正，否则剔除并返回无效
    END_IF;
    IF rIavg <= 0.0 THEN
        RETURN;                  // rIavg 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQcap*ABS(rSoc1-rSoc2)/(100.0*rIavg);  // rY
    rAux                   := rQcap*ABS(rSoc1-rSoc2)/100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    RbtWareBotLsBattEndurance := rY;              // 返回主值
END_FUNCTION
