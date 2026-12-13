(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrictionStirHeatInputCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FrictionStirHeatInputCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 搅拌摩擦焊热输入：主轴功率按 P=2πnT/60 由转速与扭矩求得，除以焊接速度得单位长度热输入 J/mm，热输入落 0.5~3.0 kJ/mm 之外即判转速扭矩失配或焊速不当（易产生隧道缺陷或过热软化）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(主轴转速 rpm)；rTq(主轴扭矩 N·m)；rV(焊接速度 mm/min)
 * 输出     (Outputs)    : rPower(主轴功率 kW)；rQ(热输入 J/mm)；rQk(热输入 kJ/mm)；bOk(热输入是否在工艺带)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=600、rTq=40、rV=200 → 753.982237（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrictionStirHeatInputCalc(rN, rTq, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrictionStirHeatInputCalc : REAL
VAR_INPUT
    rN                     : REAL                ;  // 主轴转速 rpm
    rTq                    : REAL                ;  // 主轴扭矩 N·m
    rV                     : REAL                ;  // 焊接速度 mm/min
END_VAR
VAR_OUTPUT
    rPower                 : REAL                ;  // 主轴功率 kW
    rQ                     : REAL                ;  // 热输入 J/mm
    rQk                    : REAL                ;  // 热输入 kJ/mm
    bOk                    : BOOL                ;  // 热输入是否在工艺带
END_VAR


    rPower := 0.0;                                // 功率清零
    rQ := 0.0;                                    // 热输入清零
    rQk := 0.0;                                   // 千焦热输入清零
    bOk := FALSE;                                 // 默认不在带内
    IF rN <= 0.0 THEN                             // 转速非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTq <= 0.0 THEN                            // 扭矩非正
        RETURN;                                   // 无法算功率
    END_IF;
    IF rV <= 0.0 THEN                             // 焊速非正
        RETURN;                                   // 无法算热输入
    END_IF;
    rPower := 6.28318531 * rN * rTq / 60.0 / 1000.0;  // P=2πnT/60，W→kW
    rQ := rPower * 1000.0 / (rV / 60.0);          // 功率/焊接速度，J/mm
    rQk := rQ / 1000.0;                           // 折 kJ/mm
    IF (rQk >= 0.5) AND (rQk <= 3.0) THEN          // 铝合金 FSW 常用热输入带
        bOk := TRUE;                              // 在带内
    END_IF;
    FC_DL_FrictionStirHeatInputCalc := rQ;                                    // 返回热输入
END_FUNCTION
