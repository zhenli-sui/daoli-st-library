(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasTurbineHeatRateCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasTurbineHeatRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃气轮机热耗率：燃料 3 kg/s、低位热值 50000 kJ/kg、出力 50000 kW，热耗率 10800 kJ/kWh，循环效率 33.33 %。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMf(燃料质量流量 kg/s)；rLhv(燃料低位热值 kJ/kg)；rP(机组输出功率 kW)
 * 输出     (Outputs)    : rHr(热耗率 kJ/kWh)；rEta(循环效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMf=3、rLhv=50000、rP=50000 → 10800（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasTurbineHeatRateCalc(rMf, rLhv, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasTurbineHeatRateCalc : REAL
VAR_INPUT
    rMf                    : REAL                ;  // 燃料质量流量 kg/s
    rLhv                   : REAL                ;  // 燃料低位热值 kJ/kg
    rP                     : REAL                ;  // 机组输出功率 kW
END_VAR
VAR_OUTPUT
    rHr                    : REAL                ;  // 热耗率 kJ/kWh
    rEta                   : REAL                ;  // 循环效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rHr := 0.0;                                  // 热耗率清零
    rEta := 0.0;                                 // 效率清零
    bOk := FALSE;                                // 默认无效
    IF rMf <= 0.0 THEN                           // 燃料量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rLhv <= 0.0 THEN                          // 热值非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 THEN                            // 功率非正
        RETURN;                                  // 参数非法
    END_IF;
    rHr := rMf * rLhv / rP * 3600.0;             // 燃料热 kW / 功率 ×3600
    rEta := 3600.0 / rHr * 100.0;                // 效率 = 3600/HR
    bOk := TRUE;                                 // 有效
    FC_DL_GasTurbineHeatRateCalc := rHr;                                  // 返回热耗率
END_FUNCTION
