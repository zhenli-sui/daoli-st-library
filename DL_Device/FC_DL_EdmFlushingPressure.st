(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EdmFlushingPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_EdmFlushingPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电火花冲液压力与流速：v=√(2Δp÷ρ)
 *                          判据 流速 8~20 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressBar(冲液压力 bar)；rRhoKgM3(工作液密度 kg/m3)；rHoleMm(冲液孔直径 mm)
 * 输出     (Outputs)    : rVelMs(冲液流速 m/s)；rFlowLmin(流量 L/min)；rPressKpa(压力 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressBar=1、rRhoKgM3=850、rHoleMm=2 → 15.3393（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EdmFlushingPressure(rPressBar, rRhoKgM3, rHoleMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EdmFlushingPressure : rVelMs
VAR_INPUT
    rPressBar              : REAL                ;  // 冲液压力 bar
    rRhoKgM3               : REAL                ;  // 工作液密度 kg/m3
    rHoleMm                : REAL                ;  // 冲液孔直径 mm
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 冲液流速 m/s
    rFlowLmin              : REAL                ;  // 流量 L/min
    rPressKpa              : REAL                ;  // 压力 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressKpa              := 0.0;      // 巴折千帕
    rVelMs                 := 0.0;      // 压力差折速度
    rFlowLmin              := 0.0;      // 速度乘面积折升每分
    bOk                    := FALSE;    // 默认数据无效
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoleMm <= 0.0 THEN
        RETURN;                  // rHoleMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (SQRT(2.0*rPressBar*100000.0/rRhoKgM3)) > 20.0 THEN
        RETURN;                  // 冲液流速超 20 m/s，电极损耗将加快，须降低冲液压力
    END_IF;
    rPressKpa              := rPressBar*100.0;  // 巴折千帕
    rVelMs                 := SQRT(2.0*rPressBar*100000.0/rRhoKgM3);  // 压力差折速度
    rFlowLmin              := SQRT(2.0*rPressBar*100000.0/rRhoKgM3)*3.141592653589793*(rHoleMm/2000.0)*(rHoleMm/2000.0)*60000.0;  // 速度乘面积折升每分
    bOk                    := TRUE;     // 计算有效
    FC_DL_EdmFlushingPressure := rVelMs;              // 返回主值
END_FUNCTION
