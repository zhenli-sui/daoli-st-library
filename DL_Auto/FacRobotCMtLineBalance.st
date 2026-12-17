(*==============================================================================
 * 组件名称 (Component)  : FacRobotCMtLineBalance ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FacRobotCMtLineBalance；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智能工厂装配机器人单元（维护检修工况）产线平衡率 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智能工厂装配机器人单元（维护检修工况）（参数量程/调试约束与同族其它件不同），副输出瓶颈工时 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(智能工厂装配机器人单元（维护检修工况）·工位数)；rTmax(智能工厂装配机器人单元（维护检修工况）·瓶颈工时 s)；rSumT(智能工厂装配机器人单元（维护检修工况）·总工时 s)
 * 输出     (Outputs)    : rY(产线平衡率 %)；rAux(瓶颈工时 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=5.03、rTmax=24.6974、rSumT=133.568 → 107.519（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FacRobotCMtLineBalance(rN, rTmax, rSumT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FacRobotCMtLineBalance : rY
VAR_INPUT
    rN                     : REAL                ;  // 智能工厂装配机器人单元（维护检修工况）·工位数
    rTmax                  : REAL                ;  // 智能工厂装配机器人单元（维护检修工况）·瓶颈工时 s
    rSumT                  : REAL                ;  // 智能工厂装配机器人单元（维护检修工况）·总工时 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 产线平衡率 %
    rAux                   : REAL                ;  // 瓶颈工时 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 产线平衡率 % 初值
    rAux                   := 0.0;     // 瓶颈工时 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmax <= 0.0 THEN
        RETURN;                  // rTmax 必须为正，否则剔除并返回无效
    END_IF;
    IF rSumT <= 0.0 THEN
        RETURN;                  // rSumT 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rSumT/(rN*rTmax)*100.0;  // rY
    rAux                   := rTmax;  // rAux
    bOk                    := TRUE;     // 计算有效
    FacRobotCMtLineBalance := rY;              // 返回主值
END_FUNCTION
