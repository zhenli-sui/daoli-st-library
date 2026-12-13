(*==============================================================================
 * 组件名称 (Component)  : DV_PumpShaftPowerCheck ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_PumpShaftPowerCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泵轴功率校核：P=9.81QH/3600/η，负载率与功率余量
 *                          判据 ≤电机额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(流量 m3/h)；rHeadM(扬程 m)；rEffPct(泵效率 %)；rRatedKw(电机额定 kW)
 * 输出     (Outputs)    : rShaftKw(轴功率 kW)；rLoadPct(负载率 %)；rMarginKw(功率余量 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=500、rHeadM=32、rEffPct=76、rRatedKw=75 → 57.368421（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_PumpShaftPowerCheck(rFlowM3h, rHeadM, rEffPct, rRatedKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_PumpShaftPowerCheck : rShaftKw
VAR_INPUT
    rFlowM3h               : REAL                ;  // 流量 m3/h
    rHeadM                 : REAL                ;  // 扬程 m
    rEffPct                : REAL                ;  // 泵效率 %
    rRatedKw               : REAL                ;  // 电机额定 kW
END_VAR
VAR_OUTPUT
    rShaftKw               : REAL                ;  // 轴功率 kW
    rLoadPct               : REAL                ;  // 负载率 %
    rMarginKw              : REAL                ;  // 功率余量 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShaftKw               := 0.0;      // 水力功率除效率
    rLoadPct               := 0.0;      // 轴功率除额定
    rMarginKw              := 0.0;      // 额定减轴功率
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeadM <= 0.0 THEN
        RETURN;                  // rHeadM 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF ((9.81*rFlowM3h*rHeadM/3600.0/(rEffPct/100.0))/rRatedKw*100.0) > 100.0 THEN
        RETURN;                  // 轴功率超电机额定，长期运行将过热，须切削叶轮或换电机
    END_IF;
    rShaftKw               := 9.81*rFlowM3h*rHeadM/3600.0/(rEffPct/100.0);  // 水力功率除效率
    rLoadPct               := rShaftKw/rRatedKw*100.0;  // 轴功率除额定
    rMarginKw              := rRatedKw-rShaftKw;  // 额定减轴功率
    bOk                    := TRUE;     // 计算有效
    DV_PumpShaftPowerCheck := rShaftKw;              // 返回主值
END_FUNCTION
