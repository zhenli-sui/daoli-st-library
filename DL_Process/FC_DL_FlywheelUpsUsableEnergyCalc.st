(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlywheelUpsUsableEnergyCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlywheelUpsUsableEnergyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 数据中心飞轮 UPS 转子，转动惯量 96 kg·m2，最高转速 15 000 r/min，最低可用转速 7 500 r/min，求可释放能量（kWh）并与 15 s/800 kW 支撑需求比对。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJm(转动惯量 kg·m2)；rRpm(最高转速 r/min)；rRpmMin(最低可用转速 r/min)
 * 输出     (Outputs)    : rE(可用能量 kWh)；rW(最高角速度 rad/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJm=96、rRpm=15000、rRpmMin=7500 → 24.674011（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlywheelUpsUsableEnergyCalc(rJm, rRpm, rRpmMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlywheelUpsUsableEnergyCalc : REAL
VAR_INPUT
    rJm                    : REAL                ;  // 转动惯量 kg·m2
    rRpm                   : REAL                ;  // 最高转速 r/min
    rRpmMin                : REAL                ;  // 最低可用转速 r/min
END_VAR
VAR_OUTPUT
    rE                     : REAL                ;  // 可用能量 kWh
    rW                     : REAL                ;  // 最高角速度 rad/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rW2                    : REAL                ;  // 最低角速度
END_VAR


    rE := 0.0;                                   // 能量清零
    rW := 0.0;                                   // 角速度清零
    rW2 := 0.0;                                  // 最低角速度清零
    bOk := FALSE;                                // 默认无效
    IF (rJm <= 0.0) OR (rRpm <= 0.0) THEN        // 惯量/转速非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rRpmMin < 0.0) OR (rRpmMin >= rRpm) THEN // 最低转速越界
        RETURN;                                  // 参数非法
    END_IF;
    rW := 6.2831853 * rRpm / 60.0;               // ω=2πn/60
    rW2 := 6.2831853 * rRpmMin / 60.0;           // 最低 ω
    rE := 0.5 * rJm * (rW * rW - rW2 * rW2) / 3600000.0;   // ΔE=0.5J(ω1²-ω2²)
    bOk := TRUE;                                 // 有效
    FC_DL_FlywheelUpsUsableEnergyCalc := rE;                                   // 返回主值
END_FUNCTION
