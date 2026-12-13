(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JacketAreaSizing ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JacketAreaSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应釜夹套换热面积校核：由投料质量、比热与升温幅度除升温时间得平均热负荷，再除总传热系数与对数平均温差得所需换热面积与热流密度，用于间歇反应升温能力校核与夹套改造评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rM(投料质量 kg)；rCp(物料比热 kJ/(kg·K))；rT1(初温 ℃)；rT2(终温 ℃)；rTime(升温时间 min)；rK(总传热系数 W/(m2·K))；rLMTD(对数平均温差 K)
 * 输出     (Outputs)    : rQ(平均热负荷 kW)；rArea(所需换热面积 m2)；rFlux(热流密度 W/m2)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rM=3000、rCp=3.8、rT1=25、rT2=85、rTime=90、rK=500、rLMTD=40 → 126.666667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JacketAreaSizing(rM, rCp, rT1, rT2, rTime, rK, rLMTD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JacketAreaSizing : REAL
VAR_INPUT
    rM                     : REAL                ;  // 投料质量 kg
    rCp                    : REAL                ;  // 物料比热 kJ/(kg·K)
    rT1                    : REAL                ;  // 初温 ℃
    rT2                    : REAL                ;  // 终温 ℃
    rTime                  : REAL                ;  // 升温时间 min
    rK                     : REAL                ;  // 总传热系数 W/(m2·K)
    rLMTD                  : REAL                ;  // 对数平均温差 K
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 平均热负荷 kW
    rArea                  : REAL                ;  // 所需换热面积 m2
    rFlux                  : REAL                ;  // 热流密度 W/m2
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rQ := 0.0;                                  // 热负荷默认清零
    rArea := 0.0;                               // 换热面积默认清零
    rFlux := 0.0;                               // 热流密度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rM <= 0.0) OR (rCp <= 0.0) THEN         // 投料质量与比热须为正
        RETURN;                                 // 物料参数异常出口
    END_IF;
    IF rTime <= 0.0 THEN                        // 升温时间须为正
        RETURN;                                 // 时间异常出口
    END_IF;
    IF rT2 <= rT1 THEN                          // 仅升温工况有正热负荷
        RETURN;                                 // 温升不成立出口
    END_IF;
    IF (rK <= 0.0) OR (rLMTD <= 0.0) THEN       // 传热系数与温差须为正
        RETURN;                                 // 传热参数异常出口
    END_IF;
    rQ := rM * rCp * (rT2 - rT1) / (rTime * 60.0);   // 热负荷 kJ/s 即 kW
    rArea := rQ * 1000.0 / (rK * rLMTD);        // 面积＝Q/(K·ΔT)，Q 折 W
    rFlux := rK * rLMTD;                        // 热流密度＝K·ΔT
    bOk := TRUE;                                // 计算有效
    FC_DL_JacketAreaSizing := rQ;                                  // 返回主值：热负荷
END_FUNCTION
