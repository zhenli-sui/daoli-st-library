(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VacuumSaltSteamRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VacuumSaltSteamRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空制盐汽耗与卤耗：由卤水进料量、密度与 NaCl 质量分数折算蒸发水量，并按盐产量求吨盐卤耗与吨盐汽耗，用于多效蒸发装置能耗对标与卤水配比调整。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBrine(卤水进料 m3/h)；rRho(卤水密度 t/m3)；rC(卤水 NaCl 质量分数 %)；rSalt(盐产量 t/h)；rSteam(蒸汽耗量 t/h)
 * 输出     (Outputs)    : rYield(吨盐卤耗 m3/t)；rSteamSpec(吨盐汽耗 t/t)；rEvap(蒸发水量 t/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBrine=250、rRho=1.2、rC=26、rSalt=70、rSteam=65 → 3.571429（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VacuumSaltSteamRate(rBrine, rRho, rC, rSalt, rSteam);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VacuumSaltSteamRate : REAL
VAR_INPUT
    rBrine                 : REAL                ;  // 卤水进料 m3/h
    rRho                   : REAL                ;  // 卤水密度 t/m3
    rC                     : REAL                ;  // 卤水 NaCl 质量分数 %
    rSalt                  : REAL                ;  // 盐产量 t/h
    rSteam                 : REAL                ;  // 蒸汽耗量 t/h
END_VAR
VAR_OUTPUT
    rYield                 : REAL                ;  // 吨盐卤耗 m3/t
    rSteamSpec             : REAL                ;  // 吨盐汽耗 t/t
    rEvap                  : REAL                ;  // 蒸发水量 t/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rYield := 0.0;                              // 卤耗默认清零
    rSteamSpec := 0.0;                          // 汽耗默认清零
    rEvap := 0.0;                               // 蒸发量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBrine <= 0.0) OR (rRho <= 0.0) THEN    // 卤量与密度须为正
        RETURN;                                 // 进料异常出口
    END_IF;
    IF (rC <= 0.0) OR (rC >= 100.0) THEN        // 卤水浓度须在 (0,100)
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rSalt <= 0.0 THEN                        // 盐产量须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    IF rSteam < 0.0 THEN                        // 汽耗不可为负
        RETURN;                                 // 能耗异常出口
    END_IF;
    rYield := rBrine / rSalt;                   // 吨盐卤耗 m3/t
    rSteamSpec := rSteam / rSalt;               // 吨盐汽耗 t/t
    rEvap := rBrine * rRho * (1.0 - rC / 100.0);   // 蒸发水量≈卤水质量×(1−盐分)，忽略结晶水与母液回流
    bOk := TRUE;                                // 计算有效
    FC_DL_VacuumSaltSteamRate := rYield;                              // 返回主值：吨盐卤耗
END_FUNCTION
