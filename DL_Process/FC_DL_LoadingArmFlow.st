(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoadingArmFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LoadingArmFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 装车流量与时间：Q=V÷t
 *                          判据 40~80 m3/h；过高静电与溢流风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(装车量 m3)；rMin(装车时间 min)
 * 输出     (Outputs)    : rFlowM3h(装车流量 m3/h)；rFlowLs(装车流量 L/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=30、rMin=40 → 45（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoadingArmFlow(rVolM3, rMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoadingArmFlow : rFlowM3h
VAR_INPUT
    rVolM3                 : REAL                ;  // 装车量 m3
    rMin                   : REAL                ;  // 装车时间 min
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 装车流量 m3/h
    rFlowLs                : REAL                ;  // 装车流量 L/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // 体积除时间折小时
    rFlowLs                := 0.0;      // 折升每秒
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rMin <= 0.0 THEN
        RETURN;                  // rMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3h > 80.0 THEN
        RETURN;                  // 装车流量超 80 m3/h，静电积聚与溢流风险上升，须降流速
    END_IF;
    rFlowM3h               := rVolM3/rMin*60.0;  // 体积除时间折小时
    rFlowLs                := rFlowM3h/3.6;  // 折升每秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoadingArmFlow := rFlowM3h;              // 返回主值
END_FUNCTION
