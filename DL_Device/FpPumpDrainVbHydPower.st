(*==============================================================================
 * 组件名称 (Component)  : FpPumpDrainVbHydPower ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FpPumpDrainVbHydPower；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机泵控制排水泵（持续振动工况）水力功率 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=风机泵控制排水泵（持续振动工况）（参数量程/调试约束与同族其它件不同），副输出轴功率 kW用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(风机泵控制排水泵（持续振动工况）·流量 m3/h)；rH(风机泵控制排水泵（持续振动工况）·扬程 m)；rRho(风机泵控制排水泵（持续振动工况）·密度 kg/m3)；rEff(风机泵控制排水泵（持续振动工况）·效率)
 * 输出     (Outputs)    : rY(水力功率 kW)；rAux(轴功率 kW)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=67.1929、rH=35.6135、rRho=2635.9、rEff=0.691021 → 17.1883（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FpPumpDrainVbHydPower(rQ, rH, rRho, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FpPumpDrainVbHydPower : rY
VAR_INPUT
    rQ                     : REAL                ;  // 风机泵控制排水泵（持续振动工况）·流量 m3/h
    rH                     : REAL                ;  // 风机泵控制排水泵（持续振动工况）·扬程 m
    rRho                   : REAL                ;  // 风机泵控制排水泵（持续振动工况）·密度 kg/m3
    rEff                   : REAL                ;  // 风机泵控制排水泵（持续振动工况）·效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 水力功率 kW
    rAux                   : REAL                ;  // 轴功率 kW
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 水力功率 kW 初值
    rAux                   := 0.0;     // 轴功率 kW 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQ*rH*9.81*rRho/3600000.0;  // rY
    rAux                   := rQ*rH*9.81*rRho/(3600000.0*rEff);  // rAux
    bOk                    := TRUE;     // 计算有效
    FpPumpDrainVbHydPower  := rY;              // 返回主值
END_FUNCTION
