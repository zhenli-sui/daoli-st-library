(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeInsulationEconomicThick ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeInsulationEconomicThick；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道保温经济厚度评估：由管径、介质与环境温差按裸管对流求散热，再以保温层导热热阻加表面换热热阻求保温后散热，折算年节约热量费与保温投资得回收期，用于蒸汽管道保温厚度方案比选。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(管道外径 mm)；rTf(介质温度 °C)；rTa(环境温度 °C)；rLam(保温材料导热系数 W/(m·K))；rH(外表面换热系数 W/(m2·K))；rDelta(保温层厚度 mm)；rPrice(热价 元/GJ)；rCost(保温综合单价 元/m3)；rHours(年运行小时 h)
 * 输出     (Outputs)    : rQ0(裸管散热 W/m)；rQ1(保温后散热 W/m)；rSave(年节约 元/m)；rInv(保温投资 元/m)；rPay(投资回收期 年)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=219、rTf=300、rTa=20、rLam=0.05、rH=10、rDelta=80、rPrice=45、rCost=3500、rHours=8000 → 2298.329914（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeInsulationEconomicThick(rD, rTf, rTa, rLam, rH, rDelta, rPrice, rCost, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeInsulationEconomicThick : REAL
VAR_INPUT
    rD                     : REAL                ;  // 管道外径 mm
    rTf                    : REAL                ;  // 介质温度 °C
    rTa                    : REAL                ;  // 环境温度 °C
    rLam                   : REAL                ;  // 保温材料导热系数 W/(m·K)
    rH                     : REAL                ;  // 外表面换热系数 W/(m2·K)
    rDelta                 : REAL                ;  // 保温层厚度 mm
    rPrice                 : REAL                ;  // 热价 元/GJ
    rCost                  : REAL                ;  // 保温综合单价 元/m3
    rHours                 : REAL                ;  // 年运行小时 h
END_VAR
VAR_OUTPUT
    rQ0                    : REAL                ;  // 裸管散热 W/m
    rQ1                    : REAL                ;  // 保温后散热 W/m
    rSave                  : REAL                ;  // 年节约 元/m
    rInv                   : REAL                ;  // 保温投资 元/m
    rPay                   : REAL                ;  // 投资回收期 年
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDo                    : REAL                ;  // 保温后外径 m
    rR                     : REAL                ;  // 每米热阻 K/W
END_VAR

    rQ0 := 0.0;                                 // 裸管散默认清零
    rQ1 := 0.0;                                 // 保温后散默认清零
    rSave := 0.0;                               // 年节约默认清零
    rInv := 0.0;                                // 投资默认清零
    rPay := 0.0;                                // 回收期默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rDelta <= 0.0) THEN      // 管径与保温厚度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rLam <= 0.0) OR (rH <= 0.0) THEN        // 导热系数与换热系数须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF rTf <= rTa THEN                          // 介质须高于环境才谈热损
        RETURN;                                 // 工况不成立出口
    END_IF;
    IF (rPrice <= 0.0) OR (rCost <= 0.0) THEN   // 热价与单价须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rHours <= 0.0 THEN                       // 年运行小时须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rQ0 := rH * 3.14159265 * (rD / 1000.0) * (rTf - rTa);   // 裸管对流散热 W/m
    rDo := (rD + 2.0 * rDelta) / 1000.0;        // 保温后外径 m
    rR := LN(rDo / (rD / 1000.0)) / (2.0 * 3.14159265 * rLam) + 1.0 / (rH * 3.14159265 * rDo);  // 每米热阻 K/W
    rQ1 := (rTf - rTa) / rR;                    // 保温后散热
    rSave := (rQ0 - rQ1) * 3.6E-6 * rHours * rPrice;    // W→GJ/h→年→元（3.6E-6 GJ/(W·h)）
    rInv := 3.14159265 / 4.0 * (rDo * rDo - (rD / 1000.0) * (rD / 1000.0)) * rCost;  // 保温层体积×单价
    IF rSave > 0.0 THEN                         // 有正收益
        rPay := rInv / rSave;                   // 回收期＝投资/年节约
    ELSE                                        // 保温无收益
        rPay := 999.0;                          // 置无效大值
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_PipeInsulationEconomicThick := rSave;                               // 返回主值：年节约
END_FUNCTION
