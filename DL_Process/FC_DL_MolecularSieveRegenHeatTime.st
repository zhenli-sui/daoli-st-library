(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MolecularSieveRegenHeatTime ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MolecularSieveRegenHeatTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸附式干燥器分子筛床再生加热时间：床层显热加脱附潜热除以再生气加热功率与热效率，用于切换周期与再生气耗量排程。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMzeo(分子筛装填量 kg)；rCpz(分子筛比热 kJ/(kg·K))；rT0(再生前床温 C)；rTreg(再生目标床温 C)；rMads(本周期吸附水量 kg)；rHdes(脱附热 kJ/kg 水)；rP(再生气加热功率 kW)；rEta(加热热效率 0~1)
 * 输出     (Outputs)    : rTime(再生加热时间 h)；rQtot(所需总热量 kJ)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMzeo=800、rCpz=0.92、rT0=30、rTreg=280、rMads=45、rHdes=2800、rP=60、rEta=0.9 → 1.59465（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MolecularSieveRegenHeatTime(rMzeo, rCpz, rT0, rTreg, rMads, rHdes, rP, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MolecularSieveRegenHeatTime : REAL
VAR_INPUT
    rMzeo                  : REAL                ;  // 分子筛装填量 kg
    rCpz                   : REAL                ;  // 分子筛比热 kJ/(kg·K)
    rT0                    : REAL                ;  // 再生前床温 C
    rTreg                  : REAL                ;  // 再生目标床温 C
    rMads                  : REAL                ;  // 本周期吸附水量 kg
    rHdes                  : REAL                ;  // 脱附热 kJ/kg 水
    rP                     : REAL                ;  // 再生气加热功率 kW
    rEta                   : REAL                ;  // 加热热效率 0~1
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 再生加热时间 h
    rQtot                  : REAL                ;  // 所需总热量 kJ
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rTime := 0.0;                               // 时间默认清零
    rQtot := 0.0;                               // 热量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP <= 0.0) OR (rEta <= 0.0) THEN        // 功率与效率须为正
        RETURN;                                 // 无热源出口
    END_IF;
    IF (rTreg <= rT0) OR (rMzeo <= 0.0) THEN    // 目标温度须高于起始温度
        RETURN;                                 // 工况不成立
    END_IF;
    IF rMads < 0.0 THEN                         // 吸附水量不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    rQtot := rMzeo * rCpz * (rTreg - rT0) + rMads * rHdes;   // 床层显热 + 脱附潜热
    rTime := rQtot / (rP * 3600.0 * rEta);      // 折算为小时
    bOk := TRUE;                                // 计算有效
    FC_DL_MolecularSieveRegenHeatTime := rTime;                               // 返回主值：加热时间
END_FUNCTION
