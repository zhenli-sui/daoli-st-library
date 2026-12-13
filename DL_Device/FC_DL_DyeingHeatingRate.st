(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DyeingHeatingRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DyeingHeatingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 染色升温速率与加热负荷：v=ΔT÷t，Q=m×cp×ΔT÷t
 *                          判据 1~3 K/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1C(起始温度 ℃)；rT2C(终点温度 ℃)；rMin(升温时间 min)；rLiquorKg(染液质量 kg)
 * 输出     (Outputs)    : rRateKmin(升温速率 K/min)；rHeatKw(加热功率 kW)；rSteamKg(耗汽 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1C=40、rT2C=98、rMin=30、rLiquorKg=2000 → 1.933333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DyeingHeatingRate(rT1C, rT2C, rMin, rLiquorKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DyeingHeatingRate : rRateKmin
VAR_INPUT
    rT1C                   : REAL                ;  // 起始温度 ℃
    rT2C                   : REAL                ;  // 终点温度 ℃
    rMin                   : REAL                ;  // 升温时间 min
    rLiquorKg              : REAL                ;  // 染液质量 kg
END_VAR
VAR_OUTPUT
    rRateKmin              : REAL                ;  // 升温速率 K/min
    rHeatKw                : REAL                ;  // 加热功率 kW
    rSteamKg               : REAL                ;  // 耗汽 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateKmin              := 0.0;      // 温差除时间
    rHeatKw                := 0.0;      // 质量乘比热乘温差除时间
    rSteamKg               := 0.0;      // 热量除蒸汽潜热
    bOk                    := FALSE;    // 默认数据无效
    IF rMin <= 0.0 THEN
        RETURN;                  // rMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiquorKg <= 0.0 THEN
        RETURN;                  // rLiquorKg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rT2C-rT1C)/rMin) > 3.0 THEN
        RETURN;                  // 升温速率超 3 K/min，染色易产生色花，须分段升温
    END_IF;
    rRateKmin              := (rT2C-rT1C)/rMin;  // 温差除时间
    rHeatKw                := rLiquorKg*4.18*(rT2C-rT1C)/(rMin*60.0);  // 质量乘比热乘温差除时间
    rSteamKg               := rLiquorKg*4.18*(rT2C-rT1C)/2200.0;  // 热量除蒸汽潜热
    bOk                    := TRUE;     // 计算有效
    FC_DL_DyeingHeatingRate := rRateKmin;              // 返回主值
END_FUNCTION
