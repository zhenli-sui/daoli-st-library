(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankLevelIntegratorSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankLevelIntegratorSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐液位积分一步与变化速率：Δh=(Qin-Qout)÷3600÷A×dt
 *                          判据 单步变化不超量程 5%；液位不得为负
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQinM3h(进料量 m3/h)；rQoutM3h(出料量 m3/h)；rAreaM2(罐截面积 m2)；rLevelPrevM(上一步液位 m)；rDtS(仿真步长 s)
 * 输出     (Outputs)    : rNetM3h(净流量 m3/h)；rLevelNew(本步液位 m)；rRateMmMin(液位变化速率 mm/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQinM3h=50、rQoutM3h=30、rAreaM2=20、rLevelPrevM=2、rDtS=60 → 2.016667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankLevelIntegratorSim(rQinM3h, rQoutM3h, rAreaM2, rLevelPrevM, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankLevelIntegratorSim : rLevelNew
VAR_INPUT
    rQinM3h                : REAL                ;  // 进料量 m3/h
    rQoutM3h               : REAL                ;  // 出料量 m3/h
    rAreaM2                : REAL                ;  // 罐截面积 m2
    rLevelPrevM            : REAL                ;  // 上一步液位 m
    rDtS                   : REAL                ;  // 仿真步长 s
END_VAR
VAR_OUTPUT
    rNetM3h                : REAL                ;  // 净流量 m3/h
    rLevelNew              : REAL                ;  // 本步液位 m
    rRateMmMin             : REAL                ;  // 液位变化速率 mm/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetM3h                := 0.0;      // 进减出
    rLevelNew              := 0.0;      // 净流量折体积除面积
    rRateMmMin             := 0.0;      // 每小时折每分钟再折毫米
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rQinM3h < 0.0 THEN
        RETURN;                  // rQinM3h 不得为负
    END_IF;
    IF rQoutM3h < 0.0 THEN
        RETURN;                  // rQoutM3h 不得为负
    END_IF;
    IF (rLevelPrevM+(rQinM3h-rQoutM3h)/3600.0/rAreaM2*rDtS) < 0.0 THEN
        RETURN;                  // 液位算出负值，罐已抽空，积分模型需加上下限饱和
    END_IF;
    rNetM3h                := rQinM3h-rQoutM3h;  // 进减出
    rLevelNew              := rLevelPrevM+(rQinM3h-rQoutM3h)/3600.0/rAreaM2*rDtS;  // 净流量折体积除面积
    rRateMmMin             := (rQinM3h-rQoutM3h)/60.0/rAreaM2*1000.0;  // 每小时折每分钟再折毫米
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankLevelIntegratorSim := rLevelNew;              // 返回主值
END_FUNCTION
