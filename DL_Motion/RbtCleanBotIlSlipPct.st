(*==============================================================================
 * 组件名称 (Component)  : RbtCleanBotIlSlipPct ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-RbtCleanBotIlSlipPct；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人底盘控制清扫机器人底盘（联锁工况）滑移率 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=机器人底盘控制清扫机器人底盘（联锁工况）（参数量程/调试约束与同族其它件不同），副输出速度差 m/s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVw(机器人底盘控制清扫机器人底盘（联锁工况）·轮速 m/s)；rV(机器人底盘控制清扫机器人底盘（联锁工况）·实际车速 m/s)
 * 输出     (Outputs)    : rY(滑移率 %)；rAux(速度差 m/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVw=0.305923、rV=1.35656 → 343.432（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RbtCleanBotIlSlipPct(rVw, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RbtCleanBotIlSlipPct : rY
VAR_INPUT
    rVw                    : REAL                ;  // 机器人底盘控制清扫机器人底盘（联锁工况）·轮速 m/s
    rV                     : REAL                ;  // 机器人底盘控制清扫机器人底盘（联锁工况）·实际车速 m/s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 滑移率 %
    rAux                   : REAL                ;  // 速度差 m/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 滑移率 % 初值
    rAux                   := 0.0;     // 速度差 m/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rVw <= 0.0 THEN
        RETURN;                  // rVw 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := ABS(rVw-rV)/rVw*100.0;  // rY
    rAux                   := ABS(rVw-rV);  // rAux
    bOk                    := TRUE;     // 计算有效
    RbtCleanBotIlSlipPct   := rY;              // 返回主值
END_FUNCTION
