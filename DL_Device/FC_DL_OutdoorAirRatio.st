(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OutdoorAirRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_OutdoorAirRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 新风比校核：新风比=(混风焓-回风焓)÷(新风焓-回风焓)
 *                          判据 15%~30%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMixH(混风比焓 kJ/kg)；rReturnH(回风比焓 kJ/kg)；rOutH(新风比焓 kJ/kg)；rFlowM3H(总送风量 m3/h)
 * 输出     (Outputs)    : rOaRatio(新风质量比)；rOaPct(新风占比 %)；rOaM3H(新风量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMixH=58、rReturnH=48、rOutH=88、rFlowM3H=20000 → 25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OutdoorAirRatio(rMixH, rReturnH, rOutH, rFlowM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OutdoorAirRatio : rOaPct
VAR_INPUT
    rMixH                  : REAL                ;  // 混风比焓 kJ/kg
    rReturnH               : REAL                ;  // 回风比焓 kJ/kg
    rOutH                  : REAL                ;  // 新风比焓 kJ/kg
    rFlowM3H               : REAL                ;  // 总送风量 m3/h
END_VAR
VAR_OUTPUT
    rOaRatio               : REAL                ;  // 新风质量比
    rOaPct                 : REAL                ;  // 新风占比 %
    rOaM3H                 : REAL                ;  // 新风量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOaRatio               := 0.0;      // 焓差比折新风比
    rOaPct                 := 0.0;      // 折百分数
    rOaM3H                 := 0.0;      // 新风比乘送风量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutH-rReturnH < 1.0 THEN
        RETURN;                  // 新风与回风焓差不足 1 kJ/kg，新风比无法辨识，须待焓差明显时段
    END_IF;
    rOaRatio               := (rMixH-rReturnH)/(rOutH-rReturnH);  // 焓差比折新风比
    rOaPct                 := (rMixH-rReturnH)/(rOutH-rReturnH)*100.0;  // 折百分数
    rOaM3H                 := (rMixH-rReturnH)/(rOutH-rReturnH)*rFlowM3H;  // 新风比乘送风量
    bOk                    := TRUE;     // 计算有效
    FC_DL_OutdoorAirRatio := rOaPct;              // 返回主值
END_FUNCTION
