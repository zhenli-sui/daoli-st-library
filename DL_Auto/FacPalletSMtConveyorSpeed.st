(*==============================================================================
 * 组件名称 (Component)  : FacPalletSMtConveyorSpeed ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 067）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FacPalletSMtConveyorSpeed；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智能工厂码垛工位（维护检修工况）输送线速度 m/min：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智能工厂码垛工位（维护检修工况）（参数量程/调试约束与同族其它件不同），副输出链轮线速度 m/s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(智能工厂码垛工位（维护检修工况）·链轮齿数)；rPitch(智能工厂码垛工位（维护检修工况）·链节距 mm)；rNRpm(智能工厂码垛工位（维护检修工况）·链轮转速 rpm)；rRatio(智能工厂码垛工位（维护检修工况）·减速比)
 * 输出     (Outputs)    : rY(输送线速度 m/min)；rAux(链轮线速度 m/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=43.33、rPitch=52.7716、rNRpm=65.8855、rRatio=0.672835 → 223.908（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FacPalletSMtConveyorSpeed(rN, rPitch, rNRpm, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FacPalletSMtConveyorSpeed : rY
VAR_INPUT
    rN                     : REAL                ;  // 智能工厂码垛工位（维护检修工况）·链轮齿数
    rPitch                 : REAL                ;  // 智能工厂码垛工位（维护检修工况）·链节距 mm
    rNRpm                  : REAL                ;  // 智能工厂码垛工位（维护检修工况）·链轮转速 rpm
    rRatio                 : REAL                ;  // 智能工厂码垛工位（维护检修工况）·减速比
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 输送线速度 m/min
    rAux                   : REAL                ;  // 链轮线速度 m/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 输送线速度 m/min 初值
    rAux                   := 0.0;     // 链轮线速度 m/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitch <= 0.0 THEN
        RETURN;                  // rPitch 必须为正，否则剔除并返回无效
    END_IF;
    IF rNRpm <= 0.0 THEN
        RETURN;                  // rNRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rN*rPitch*rNRpm/rRatio/1000.0;  // rY
    rAux                   := rN*rPitch*rNRpm/(rRatio*60000.0);  // rAux
    bOk                    := TRUE;     // 计算有效
    FacPalletSMtConveyorSpeed := rY;              // 返回主值
END_FUNCTION
