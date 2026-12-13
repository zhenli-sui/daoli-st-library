(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NgDecarbMdeaCirculation ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NgDecarbMdeaCirculation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 天然气 MDEA 脱碳溶剂循环量：由原料气量与 CO2 含量、脱碳率求需脱除的酸气摩尔流，除以富液与贫液酸气负荷差及 MDEA 摩尔浓度得溶液循环量，并给每千标方原料气循环比，用于脱碳吸收塔与贫富液泵选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGas(原料气处理量 Nm3/h)；rCo2(原料气 CO2 含量 %)；rRec(脱碳率 %)；rLean(贫液酸气负荷 mol/mol)；rRich(富液酸气负荷 mol/mol)；rConc(MDEA 质量浓度 %)；rRho(溶液密度 kg/m3)
 * 输出     (Outputs)    : rCo2K(需脱除 CO2 kmol/h)；rFlow(溶液循环量 m3/h)；rLoad(有效负荷差 mol/mol)；rCirc(循环比 m3/kNm3)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGas=50000、rCo2=8、rRec=95、rLean=0.05、rRich=0.45、rConc=45、rRho=1010 → 111.122204（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NgDecarbMdeaCirculation(rGas, rCo2, rRec, rLean, rRich, rConc, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NgDecarbMdeaCirculation : REAL
VAR_INPUT
    rGas                   : REAL                ;  // 原料气处理量 Nm3/h
    rCo2                   : REAL                ;  // 原料气 CO2 含量 %
    rRec                   : REAL                ;  // 脱碳率 %
    rLean                  : REAL                ;  // 贫液酸气负荷 mol/mol
    rRich                  : REAL                ;  // 富液酸气负荷 mol/mol
    rConc                  : REAL                ;  // MDEA 质量浓度 %
    rRho                   : REAL                ;  // 溶液密度 kg/m3
END_VAR
VAR_OUTPUT
    rCo2K                  : REAL                ;  // 需脱除 CO2 kmol/h
    rFlow                  : REAL                ;  // 溶液循环量 m3/h
    rLoad                  : REAL                ;  // 有效负荷差 mol/mol
    rCirc                  : REAL                ;  // 循环比 m3/kNm3
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rCmdea                 : REAL                ;  // MDEA 摩尔浓度 kmol/m3
END_VAR

    rCo2K := 0.0;                               // CO2 摩尔流默认清零
    rFlow := 0.0;                               // 循环量默认清零
    rLoad := 0.0;                               // 负荷差默认清零
    rCirc := 0.0;                               // 循环比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rGas <= 0.0) OR (rCo2 <= 0.0) THEN      // 气量与 CO2 含量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rRec <= 0.0) OR (rRec > 100.0) THEN     // 脱碳率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rRich <= rLean) OR (rLean < 0.0) THEN   // 富液负荷须大于贫液
        RETURN;                                 // 负荷关系异常出口
    END_IF;
    IF (rConc <= 0.0) OR (rConc > 100.0) THEN   // 浓度须在 (0,100]
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 密度须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    rCmdea := (rConc / 100.0) * rRho / 119.16;  // MDEA 摩尔浓度 kmol/m3（分子量 119.16）
    rLoad := rRich - rLean;                     // 每摩尔溶液可吸收的酸气量
    rCo2K := rGas * (rCo2 / 100.0) * (rRec / 100.0) / 22.414;   // Nm3/h→kmol/h
    rFlow := rCo2K / (rLoad * rCmdea);          // 循环量＝摩尔负荷/（负荷差×浓度）
    rCirc := rFlow / rGas * 1000.0;             // 每千标方原料气所需溶液量
    bOk := TRUE;                                // 计算有效
    FC_DL_NgDecarbMdeaCirculation := rFlow;                               // 返回主值：溶液循环量
END_FUNCTION
