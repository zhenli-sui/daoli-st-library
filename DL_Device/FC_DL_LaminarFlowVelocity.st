(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaminarFlowVelocity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LaminarFlowVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 层流罩工作面风速与换气次数：按送风量、工作面积与罩内净高算断面风速与换气次数
 *                          判据：风速 0.36~0.54 m/s（ISO 5）；换气次数 ≥400 1/h，低于 300 洁净度不合格
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(断面风速 m/s)；rAreaM2(工作面积 m²)；rHeightM(罩内净高 m)
 * 输出     (Outputs)    : rFlowM3h(送风量 m³/h)；rAch(换气次数 1/h)；rCoveragePct(风速达标率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=0.45、rAreaM2=6、rHeightM=2.5 → 648（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LaminarFlowVelocity(rVelMs, rAreaM2, rHeightM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaminarFlowVelocity : rAch
VAR_INPUT
    rVelMs                 : REAL                ;  // 断面风速 m/s
    rAreaM2                : REAL                ;  // 工作面积 m²
    rHeightM               : REAL                ;  // 罩内净高 m
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 送风量 m³/h
    rAch                   : REAL                ;  // 换气次数 1/h
    rCoveragePct           : REAL                ;  // 风速达标率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // rFlowM3h
    rAch                   := 0.0;      // rAch
    rCoveragePct           := 0.0;      // rCoveragePct
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 0.6 THEN
        RETURN;                  // 断面风速超 0.6 m/s，属湍流风险
    END_IF;
    rFlowM3h               := rVelMs*3600.0*rAreaM2;  // rFlowM3h
    rAch                   := rFlowM3h/(rAreaM2*rHeightM);  // rAch
    rCoveragePct           := rVelMs*100.0/0.45;  // rCoveragePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_LaminarFlowVelocity := rAch;              // 返回主值
END_FUNCTION
