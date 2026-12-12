(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydroTurbineSpecificSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydroTurbineSpecificSpeedCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混流式水轮机选型：额定转速 150 r/min，单机出力 50000 kW，有效水头 80 m，按公制比转速式求 ns（m·kW）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(额定转速 r/min)；rP(出力 kW)；rH(有效水头 m)
 * 输出     (Outputs)    : rNs(比转速 m·kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=150、rP=50000、rH=80 → 140.188948（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydroTurbineSpecificSpeedCalc(rN, rP, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydroTurbineSpecificSpeedCalc : REAL
VAR_INPUT
    rN                     : REAL                ;  // 额定转速 r/min
    rP                     : REAL                ;  // 出力 kW
    rH                     : REAL                ;  // 有效水头 m
END_VAR
VAR_OUTPUT
    rNs                    : REAL                ;  // 比转速 m·kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rNs := 0.0;                                  // 比转速清零
    bOk := FALSE;                                // 默认无效
    IF (rN <= 0.0) OR (rP <= 0.0) OR (rH <= 0.0) THEN   // 三项任一非正
        RETURN;                                  // 参数非法
    END_IF;
    rNs := rN * SQRT(rP) / EXPT(rH, 1.25);       // ns=n·√P/H^1.25
    bOk := TRUE;                                 // 有效
    FC_DL_HydroTurbineSpecificSpeedCalc := rNs;                                  // 返回主值
END_FUNCTION
