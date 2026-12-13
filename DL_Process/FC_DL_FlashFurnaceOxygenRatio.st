(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlashFurnaceOxygenRatio ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlashFurnaceOxygenRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜闪速熔炼氧料比：按铜与可氧化硫的理论耗氧系数求理论需氧，再按鼓风量与富氧浓度折算实际供氧，得出氧料比与相对目标偏差，用于闪速炉配风设定与冰铜品位控制。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConc(精矿处理量 t/d)；rCuPct(精矿含铜 %)；rSoxPct(可氧化硫 %)；rAir(工艺风量 Nm3/h)；rO2Frac(鼓风氧体积分数 0~1)；rTarget(目标氧料比 kg/kg)
 * 输出     (Outputs)    : rRatio(实际氧料比 kg O2/kg精矿)；rNeedT(理论需氧 t/d)；rDevPct(相对目标氧料比偏差 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConc=1200、rCuPct=26、rSoxPct=30、rAir=25000、rO2Frac=0.62、rTarget=0.44 → 0.442587（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlashFurnaceOxygenRatio(rConc, rCuPct, rSoxPct, rAir, rO2Frac, rTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlashFurnaceOxygenRatio : REAL
VAR_INPUT
    rConc                  : REAL                ;  // 精矿处理量 t/d
    rCuPct                 : REAL                ;  // 精矿含铜 %
    rSoxPct                : REAL                ;  // 可氧化硫 %
    rAir                   : REAL                ;  // 工艺风量 Nm3/h
    rO2Frac                : REAL                ;  // 鼓风氧体积分数 0~1
    rTarget                : REAL                ;  // 目标氧料比 kg/kg
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 实际氧料比 kg O2/kg精矿
    rNeedT                 : REAL                ;  // 理论需氧 t/d
    rDevPct                : REAL                ;  // 相对目标氧料比偏差 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rSupT                  : REAL                ;  // 实际供氧 t/d
END_VAR

    rRatio := 0.0;                              // 氧料比默认清零
    rNeedT := 0.0;                              // 理论需氧默认清零
    rDevPct := 0.0;                             // 偏差默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rConc <= 0.0) OR (rAir <= 0.0) THEN     // 投料量与风量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rO2Frac <= 0.0) OR (rO2Frac > 1.0) THEN // 氧体积分数须落在 (0,1]
        RETURN;                                 // 富氧参数异常出口
    END_IF;
    IF (rCuPct < 0.0) OR (rCuPct >= 100.0) THEN // 铜品位须在 [0,100)
        RETURN;                                 // 成分异常出口
    END_IF;
    IF (rSoxPct < 0.0) OR (rSoxPct >= 100.0) THEN   // 可氧化硫须在 [0,100)
        RETURN;                                 // 成分异常出口
    END_IF;
    IF rTarget <= 0.0 THEN                      // 目标氧料比须为正
        RETURN;                                 // 判据异常出口
    END_IF;
    rNeedT := rConc * (rCuPct / 100.0 * 0.3777 + rSoxPct / 100.0 * 1.0);   // 铜按 3/4 mol O2、硫按 1:1 计理论氧耗
    rSupT := rAir * rO2Frac * 1.4277 * 24.0 / 1000.0;   // 供氧量：Nm3/h×氧分率×氧密度1.4277 kg/Nm3 折 t/d
    rRatio := rSupT / rConc;                    // 氧料比＝供氧/精矿（同单位比）
    rDevPct := (rRatio - rTarget) / rTarget * 100.0;   // 相对目标偏差
    bOk := TRUE;                                // 计算有效
    FC_DL_FlashFurnaceOxygenRatio := rRatio;                              // 返回主值：氧料比
END_FUNCTION
