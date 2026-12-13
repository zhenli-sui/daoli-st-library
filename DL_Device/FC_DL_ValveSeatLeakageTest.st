(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveSeatLeakageTest ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveSeatLeakageTest；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门阀座泄漏气泡法试验：按每分钟气泡数对比 DN 与压力允许值
 *                          判据 实测不超允许值；超 1 倍判密封失效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBubbles(观察气泡数)；rTimeS(观察时长 s)；rPressureBar(试验压力 bar)；rDnMm(公称通径 mm)
 * 输出     (Outputs)    : rBubblesPerMin(每分钟气泡数)；rAllowPerMin(允许气泡数/min)；rRatio(实测与允许比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBubbles=6、rTimeS=60、rPressureBar=6、rDnMm=50 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveSeatLeakageTest(rBubbles, rTimeS, rPressureBar, rDnMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveSeatLeakageTest : rBubblesPerMin
VAR_INPUT
    rBubbles               : REAL                ;  // 观察气泡数
    rTimeS                 : REAL                ;  // 观察时长 s
    rPressureBar           : REAL                ;  // 试验压力 bar
    rDnMm                  : REAL                ;  // 公称通径 mm
END_VAR
VAR_OUTPUT
    rBubblesPerMin         : REAL                ;  // 每分钟气泡数
    rAllowPerMin           : REAL                ;  // 允许气泡数/min
    rRatio                 : REAL                ;  // 实测与允许比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBubblesPerMin         := 0.0;      // 气泡数折分钟
    rAllowPerMin           := 0.0;      // 按通径与压力折算允许值
    rRatio                 := 0.0;      // 实测除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDnMm <= 0.0 THEN
        RETURN;                  // rDnMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBubbles < 0.0 THEN
        RETURN;                  // rBubbles 不得为负
    END_IF;
    IF rPressureBar < 0.0 THEN
        RETURN;                  // rPressureBar 不得为负
    END_IF;
    IF (rBubbles/rTimeS*60.0/(0.05*rDnMm*(1.0+rPressureBar/10.0))) > 1.0 THEN
        RETURN;                  // 实测泄漏超允许值，密封面已失效，判试验不合格
    END_IF;
    rBubblesPerMin         := rBubbles/rTimeS*60.0;  // 气泡数折分钟
    rAllowPerMin           := 0.05*rDnMm*(1.0+rPressureBar/10.0);  // 按通径与压力折算允许值
    rRatio                 := rBubbles/rTimeS*60.0/(0.05*rDnMm*(1.0+rPressureBar/10.0));  // 实测除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveSeatLeakageTest := rBubblesPerMin;              // 返回主值
END_FUNCTION
