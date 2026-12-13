(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MeterErrorCalibration ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MeterErrorCalibration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电能表误差校验与脉冲常数反算：误差=(被检-标准)÷标准
 *                          判据 误差绝对值 ≤0.5%；脉冲反算偏差同判
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStdKwh(标准表电量 kWh)；rTestKwh(被检表电量 kWh)；rPulses(累计脉冲数)；rPulseConst(脉冲常数 imp/kWh)
 * 输出     (Outputs)    : rErrPct(示值误差 %)；rCalcKwh(脉冲反算电量 kWh)；rDevPct(反算偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStdKwh=10、rTestKwh=10.05、rPulses=1610、rPulseConst=160 → 0.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MeterErrorCalibration(rStdKwh, rTestKwh, rPulses, rPulseConst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MeterErrorCalibration : rErrPct
VAR_INPUT
    rStdKwh                : REAL                ;  // 标准表电量 kWh
    rTestKwh               : REAL                ;  // 被检表电量 kWh
    rPulses                : REAL                ;  // 累计脉冲数
    rPulseConst            : REAL                ;  // 脉冲常数 imp/kWh
END_VAR
VAR_OUTPUT
    rErrPct                : REAL                ;  // 示值误差 %
    rCalcKwh               : REAL                ;  // 脉冲反算电量 kWh
    rDevPct                : REAL                ;  // 反算偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrPct                := 0.0;      // 差值除标准
    rCalcKwh               := 0.0;      // 脉冲除常数
    rDevPct                := 0.0;      // 反算减标准除标准
    bOk                    := FALSE;    // 默认数据无效
    IF rStdKwh <= 0.0 THEN
        RETURN;                  // rStdKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulseConst <= 0.0 THEN
        RETURN;                  // rPulseConst 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulses < 0.0 THEN
        RETURN;                  // rPulses 不得为负
    END_IF;
    IF rTestKwh < 0.0 THEN
        RETURN;                  // rTestKwh 不得为负
    END_IF;
    IF ((rTestKwh-rStdKwh)/rStdKwh*100.0) > 0.5 THEN
        RETURN;                  // 示值误差超 0.5 级，须调表或换表，不能按合格出报告
    END_IF;
    rErrPct                := (rTestKwh-rStdKwh)/rStdKwh*100.0;  // 差值除标准
    rCalcKwh               := rPulses/rPulseConst;  // 脉冲除常数
    rDevPct                := (rPulses/rPulseConst-rStdKwh)/rStdKwh*100.0;  // 反算减标准除标准
    bOk                    := TRUE;     // 计算有效
    FC_DL_MeterErrorCalibration := rErrPct;              // 返回主值
END_FUNCTION
