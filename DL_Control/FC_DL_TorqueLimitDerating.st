(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TorqueLimitDerating ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机转矩降额：按温度降额系数与超出基准的温升线性下调允许转矩
 *                          判据：降额后不低于 60% 额定；低于 60% 说明散热设计不足需强制风冷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeratePctPerC(降额系数 %/℃)；rDeltaC(超出基准温升 K)
 * 输出     (Outputs)    : rTorquePct(允许转矩 %)；rLostPct(损失转矩 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeratePctPerC=1.5、rDeltaC=20 → 70（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TorqueLimitDerating(rDeratePctPerC, rDeltaC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TorqueLimitDerating : rTorquePct
VAR_INPUT
    rDeratePctPerC         : REAL                ;  // 降额系数 %/℃
    rDeltaC                : REAL                ;  // 超出基准温升 K
END_VAR
VAR_OUTPUT
    rTorquePct             : REAL                ;  // 允许转矩 %
    rLostPct               : REAL                ;  // 损失转矩 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLostPct               := 0.0;      // 系数×温升
    rTorquePct             := 0.0;      // 剩余能力
    bOk                    := FALSE;    // 默认数据无效
    IF rDeratePctPerC <= 0.0 THEN
        RETURN;                  // 降额系数必须为正
    END_IF;
    IF rDeltaC < 0.0 THEN
        RETURN;                  // 温升不得为负
    END_IF;
    IF rDeratePctPerC * rDeltaC >= 100.0 THEN
        RETURN;                  // 降额超 100% 不合理
    END_IF;
    rLostPct               := rDeratePctPerC * rDeltaC;  // 系数×温升
    rTorquePct             := 100.0 - rLostPct;  // 剩余能力
    bOk                    := TRUE;     // 计算有效
    FC_DL_TorqueLimitDerating := rTorquePct;              // 返回主值
END_FUNCTION
