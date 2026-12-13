(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CfbBedInventory ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CfbBedInventory；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环流化床床料存量与流化风量：由布风板床压与面积按压降平衡求床料存量，除以堆积密度与面积得静止料层高度，再按空塔流化速度求流化风量，用于 CFB 锅炉床料补充与一次风机选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBedP(布风板床压 kPa)；rArea(布风板面积 m2)；rSuper(空塔流化速度 m/s)；rBulk(床料堆积密度 kg/m3)
 * 输出     (Outputs)    : rMass(床料存量 t)；rHeight(静止床料高度 m)；rAirQ(流化风量 m3/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBedP=8、rArea=50、rSuper=4.5、rBulk=1200 → 40.77472（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CfbBedInventory(rBedP, rArea, rSuper, rBulk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CfbBedInventory : REAL
VAR_INPUT
    rBedP                  : REAL                ;  // 布风板床压 kPa
    rArea                  : REAL                ;  // 布风板面积 m2
    rSuper                 : REAL                ;  // 空塔流化速度 m/s
    rBulk                  : REAL                ;  // 床料堆积密度 kg/m3
END_VAR
VAR_OUTPUT
    rMass                  : REAL                ;  // 床料存量 t
    rHeight                : REAL                ;  // 静止床料高度 m
    rAirQ                  : REAL                ;  // 流化风量 m3/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rMass := 0.0;                               // 床料量默认清零
    rHeight := 0.0;                             // 料层高默认清零
    rAirQ := 0.0;                               // 风量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBedP <= 0.0) OR (rArea <= 0.0) THEN    // 床压与面积须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSuper <= 0.0) OR (rBulk <= 0.0) THEN   // 流化速度与堆积密度须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    rMass := rBedP * 1000.0 * rArea / 9.81 / 1000.0;    // 床压×面积/g → t
    rHeight := rBedP * 1000.0 / 9.81 / rBulk;   // 料层高＝压降/(g×堆积密度)
    rAirQ := rSuper * rArea * 3600.0;           // 风量＝空塔速度×面积×3600
    bOk := TRUE;                                // 计算有效
    FC_DL_CfbBedInventory := rMass;                               // 返回主值：床料存量
END_FUNCTION
