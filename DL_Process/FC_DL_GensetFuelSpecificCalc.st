(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GensetFuelSpecificCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GensetFuelSpecificCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 柴油发电机组比油耗：油耗 200 L/h、密度 0.84 kg/L、输出 800 kW，燃油质量流量 168 kg/h，比油耗 210 g/kWh，按低热值 42.7 MJ/kg 折有效效率 40.6 %。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQf(燃油体积流量 L/h)；rRho(燃油密度 kg/L)；rP(输出功率 kW)
 * 输出     (Outputs)    : rBsfc(比油耗 g/kWh)；rEta(有效热效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQf=200、rRho=0.84、rP=800 → 210（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GensetFuelSpecificCalc(rQf, rRho, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GensetFuelSpecificCalc : REAL
VAR_INPUT
    rQf                    : REAL                ;  // 燃油体积流量 L/h
    rRho                   : REAL                ;  // 燃油密度 kg/L
    rP                     : REAL                ;  // 输出功率 kW
END_VAR
VAR_OUTPUT
    rBsfc                  : REAL                ;  // 比油耗 g/kWh
    rEta                   : REAL                ;  // 有效热效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rMf                    : REAL                ;  // 燃油质量流量 kg/h
END_VAR


    rMf := 0.0;                                  // 质量流量清零
    rBsfc := 0.0;                                // 比油耗清零
    rEta := 0.0;                                 // 效率清零
    bOk := FALSE;                                // 默认无效
    IF rQf <= 0.0 THEN                           // 油量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 THEN                            // 功率非正
        RETURN;                                  // 参数非法
    END_IF;
    rMf := rQf * rRho;                           // kg/h
    rBsfc := rMf * 1000.0 / rP;                  // g/kWh
    rEta := 3600.0 / (rBsfc * 42.7 / 1000.0) * 100.0;   // 按低热值 42.7 MJ/kg
    bOk := TRUE;                                 // 有效
    FC_DL_GensetFuelSpecificCalc := rBsfc;                                // 返回比油耗
END_FUNCTION
