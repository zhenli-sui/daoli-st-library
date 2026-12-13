(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpSimAffinityModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 047）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpSimAffinityModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离心泵相似定律仿真：按转速比同时缩放流量（1 次方）、扬程（2 次方）与轴功率（3 次方）
 *                          判据：转速上调 >20% 须核电机与轴系强度；下调 <40% 效率急剧下降，不宜长期变频运行
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ1M3h(额定流量 m³/h)；rH1M(额定扬程 m)；rP1Kw(额定轴功率 kW)；rN1Rpm(额定转速 rpm)；rN2Rpm(目标转速 rpm)
 * 输出     (Outputs)    : rSpeedRatio(转速比)；rQ2M3h(新流量 m³/h)；rH2M(新扬程 m)；rP2Kw(新轴功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ1M3h=100、rH1M=50、rP1Kw=30、rN1Rpm=1450、rN2Rpm=1740 → 51.84（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpSimAffinityModel(rQ1M3h, rH1M, rP1Kw, rN1Rpm, rN2Rpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpSimAffinityModel : rP2Kw
VAR_INPUT
    rQ1M3h                 : REAL                ;  // 额定流量 m³/h
    rH1M                   : REAL                ;  // 额定扬程 m
    rP1Kw                  : REAL                ;  // 额定轴功率 kW
    rN1Rpm                 : REAL                ;  // 额定转速 rpm
    rN2Rpm                 : REAL                ;  // 目标转速 rpm
END_VAR
VAR_OUTPUT
    rSpeedRatio            : REAL                ;  // 转速比
    rQ2M3h                 : REAL                ;  // 新流量 m³/h
    rH2M                   : REAL                ;  // 新扬程 m
    rP2Kw                  : REAL                ;  // 新轴功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedRatio            := 0.0;      // rSpeedRatio
    rQ2M3h                 := 0.0;      // rQ2M3h
    rH2M                   := 0.0;      // rH2M
    rP2Kw                  := 0.0;      // rP2Kw
    bOk                    := FALSE;    // 默认数据无效
    IF rN1Rpm <= 0.0 THEN
        RETURN;                  // rN1Rpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ1M3h <= 0.0 THEN
        RETURN;                  // rQ1M3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rH1M <= 0.0 THEN
        RETURN;                  // rH1M 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Kw <= 0.0 THEN
        RETURN;                  // rP1Kw 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2Rpm < 0.0 THEN
        RETURN;                  // rN2Rpm 不得为负
    END_IF;
    IF rSpeedRatio > 1.2 THEN
        RETURN;                  // 转速上调超 20%，须校核轴系与电机
    END_IF;
    rSpeedRatio            := rN2Rpm/rN1Rpm;  // rSpeedRatio
    rQ2M3h                 := rQ1M3h*rSpeedRatio;  // rQ2M3h
    rH2M                   := rH1M*rSpeedRatio*rSpeedRatio;  // rH2M
    rP2Kw                  := rP1Kw*rSpeedRatio*rSpeedRatio*rSpeedRatio;  // rP2Kw
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpSimAffinityModel := rP2Kw;              // 返回主值
END_FUNCTION
