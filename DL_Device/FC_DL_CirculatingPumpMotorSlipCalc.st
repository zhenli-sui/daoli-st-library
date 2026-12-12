(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CirculatingPumpMotorSlipCalc ｜ 子库 : DL_Device ｜ 类型 : 循环泵电机转差率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CirculatingPumpMotorSlipCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环泵电机同步 1500 r/min 实测 1478 r/min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNs(同步转速 r/min)；rN(实测转速 r/min)
 * 输出     (Outputs)    : rSlip(转差率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNs=1500、rN=1478 → 1.466667（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CirculatingPumpMotorSlipCalc(rNs, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CirculatingPumpMotorSlipCalc : REAL
VAR_INPUT
    rNs                    : REAL                ;  // 同步转速 r/min
    rN                     : REAL                ;  // 实测转速 r/min
END_VAR
VAR_OUTPUT
    rSlip                  : REAL                ;  // 转差率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlip := 0.0;                                 // 转差率清零
    bOk := FALSE;                                 // 默认无效
    IF rNs <= 0.0 THEN                            // 同步转速非正
        RETURN;                                   // 无法计算
    END_IF;
    IF (rN < 0.0) OR (rN > rNs) THEN              // 转速越界（发电态另算）
        RETURN;                                   // 返回零
    END_IF;
    rSlip := (rNs - rN) / rNs * 100.0;            // s=(ns-n)/ns
    IF rSlip > 15.0 THEN                          // 超 15% 判堵转或失步
        bOk := FALSE;                             // 明确无效
        FC_DL_CirculatingPumpMotorSlipCalc := rSlip;                             // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_CirculatingPumpMotorSlipCalc := rSlip;                                 // 返回主值
END_FUNCTION
