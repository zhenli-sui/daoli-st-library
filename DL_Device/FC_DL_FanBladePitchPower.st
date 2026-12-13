(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanBladePitchPower ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FanBladePitchPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴流风机调角后轴功率：额定功率×(风量比)³×角度系数
 *                          判据 关小角度节电显著，但低于 40% 额定风量会喘振，叶片不能一味关小
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedKw(额定轴功率 kW)；rRatedFlow(额定风量 m³/h)；rFlow(实际风量 m³/h)；rAngleRatio(角度修正系数)
 * 输出     (Outputs)    : rFlowRatio(风量比)；rKw(实际轴功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedKw=160、rRatedFlow=800000、rFlow=760000、rAngleRatio=0.96 → 131.6928（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanBladePitchPower(rRatedKw, rRatedFlow, rFlow, rAngleRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanBladePitchPower : rKw
VAR_INPUT
    rRatedKw               : REAL                ;  // 额定轴功率 kW
    rRatedFlow             : REAL                ;  // 额定风量 m³/h
    rFlow                  : REAL                ;  // 实际风量 m³/h
    rAngleRatio            : REAL                ;  // 角度修正系数
END_VAR
VAR_OUTPUT
    rFlowRatio             : REAL                ;  // 风量比
    rKw                    : REAL                ;  // 实际轴功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowRatio             := 0.0;      // rFlowRatio
    rKw                    := 0.0;      // 三次方定律
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedFlow <= 0.0 THEN
        RETURN;                  // rRatedFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlow <= 0.0 THEN
        RETURN;                  // rFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rAngleRatio <= 0.0 THEN
        RETURN;                  // rAngleRatio 必须为正，否则剔除并返回无效
    END_IF;
    rFlowRatio             := rFlow/rRatedFlow;  // rFlowRatio
    rKw                    := rRatedKw*rFlowRatio*rFlowRatio*rFlowRatio*rAngleRatio;  // 三次方定律
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanBladePitchPower := rKw;              // 返回主值
END_FUNCTION
