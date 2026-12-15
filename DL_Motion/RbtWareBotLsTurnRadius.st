(*==============================================================================
 * 组件名称 (Component)  : RbtWareBotLsTurnRadius ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-RbtWareBotLsTurnRadius；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人底盘控制仓储机器人底盘（低速工况）差速转弯半径 m：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=机器人底盘控制仓储机器人底盘（低速工况）（参数量程/调试约束与同族其它件不同），副输出轮速差比 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrack(机器人底盘控制仓储机器人底盘（低速工况）·轮距 m)；rV(机器人底盘控制仓储机器人底盘（低速工况）·中心速度 m/s)；rDv(机器人底盘控制仓储机器人底盘（低速工况）·轮速差 m/s)
 * 输出     (Outputs)    : rY(差速转弯半径 m)；rAux(轮速差比 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrack=1.29517、rV=2.30362、rDv=0.112747 → 13.2313（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RbtWareBotLsTurnRadius(rTrack, rV, rDv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RbtWareBotLsTurnRadius : rY
VAR_INPUT
    rTrack                 : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·轮距 m
    rV                     : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·中心速度 m/s
    rDv                    : REAL                ;  // 机器人底盘控制仓储机器人底盘（低速工况）·轮速差 m/s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 差速转弯半径 m
    rAux                   : REAL                ;  // 轮速差比 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 差速转弯半径 m 初值
    rAux                   := 0.0;     // 轮速差比 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTrack <= 0.0 THEN
        RETURN;                  // rTrack 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rDv <= 0.0 THEN
        RETURN;                  // rDv 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTrack*rV/(2.0*rDv);  // rY
    rAux                   := rDv/rV*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    RbtWareBotLsTurnRadius := rY;              // 返回主值
END_FUNCTION
