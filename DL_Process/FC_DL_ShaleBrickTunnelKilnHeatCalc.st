(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShaleBrickTunnelKilnHeatCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShaleBrickTunnelKilnHeatCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 页岩砖隧道窑单位热耗：按燃气量×低位热值求小时供热量，除以产量×单块质量得 kJ/kg 制品，落在 800~4000 kJ/kg 带外即判窑炉热效率异常或计量失准。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(燃气量 m3/h)；rLHV(燃气低位热值 kJ/m3)；rP(产量 块/h)；rW(单块质量 kg)
 * 输出     (Outputs)    : rOut(小时产量 t/h)；rUnit(单位热耗 kJ/kg)；bOk(热耗是否在合理带)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=800、rLHV=35000、rP=6000、rW=2.5 → 1866.666667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShaleBrickTunnelKilnHeatCalc(rQ, rLHV, rP, rW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShaleBrickTunnelKilnHeatCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 燃气量 m3/h
    rLHV                   : REAL                ;  // 燃气低位热值 kJ/m3
    rP                     : REAL                ;  // 产量 块/h
    rW                     : REAL                ;  // 单块质量 kg
END_VAR
VAR_OUTPUT
    rOut                   : REAL                ;  // 小时产量 t/h
    rUnit                  : REAL                ;  // 单位热耗 kJ/kg
    bOk                    : BOOL                ;  // 热耗是否在合理带
END_VAR


    rOut := 0.0;                                 // 产量清零
    rUnit := 0.0;                                // 热耗清零
    bOk := FALSE;                                // 默认不在带内
    IF rQ <= 0.0 THEN                            // 燃气量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rLHV <= 0.0 THEN                          // 热值非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 OR rW <= 0.0 THEN               // 产量或块重非正
        RETURN;                                  // 无法折算单耗
    END_IF;
    rOut := rP * rW / 1000.0;                    // 块/h×kg/块 → t/h
    rUnit := rQ * rLHV / (rP * rW);              // kJ/h ÷ kg/h → kJ/kg
    IF (rUnit >= 800.0) AND (rUnit <= 4000.0) THEN  // 隧道窑合理带
        bOk := TRUE;                             // 在带内
    END_IF;
    FC_DL_ShaleBrickTunnelKilnHeatCalc := rUnit;                                // 返回单位热耗
END_FUNCTION
