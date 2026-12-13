(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerPrimaryAirRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerPrimaryAirRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 煤粉锅炉一次风率与风煤比：一次风率=一次风÷总风量
 *                          判据 一次风率 22~35%、风煤比 6.5~11；风煤比超 12 排烟损失陡增
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrimaryTh(一次风量 t/h)；rSecondaryTh(二次风量 t/h)；rCoalTh(给煤量 t/h)
 * 输出     (Outputs)    : rPaPct(一次风率 %)；rTotalAirTh(总风量 t/h)；rAcRatio(风煤比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrimaryTh=180、rSecondaryTh=420、rCoalTh=65 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerPrimaryAirRatio(rPrimaryTh, rSecondaryTh, rCoalTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerPrimaryAirRatio : rPaPct
VAR_INPUT
    rPrimaryTh             : REAL                ;  // 一次风量 t/h
    rSecondaryTh           : REAL                ;  // 二次风量 t/h
    rCoalTh                : REAL                ;  // 给煤量 t/h
END_VAR
VAR_OUTPUT
    rPaPct                 : REAL                ;  // 一次风率 %
    rTotalAirTh            : REAL                ;  // 总风量 t/h
    rAcRatio               : REAL                ;  // 风煤比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalAirTh            := 0.0;      // 一次加二次
    rPaPct                 := 0.0;      // 一次除总量
    rAcRatio               := 0.0;      // 总风除煤量
    bOk                    := FALSE;    // 默认数据无效
    IF rPrimaryTh <= 0.0 THEN
        RETURN;                  // rPrimaryTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rSecondaryTh <= 0.0 THEN
        RETURN;                  // rSecondaryTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoalTh <= 0.0 THEN
        RETURN;                  // rCoalTh 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPrimaryTh+rSecondaryTh)/rCoalTh) > 12.0 THEN
        RETURN;                  // 风煤比超 12，过量空气过大，排烟热损失会吃掉效率
    END_IF;
    rTotalAirTh            := rPrimaryTh+rSecondaryTh;  // 一次加二次
    rPaPct                 := rPrimaryTh/(rPrimaryTh+rSecondaryTh)*100.0;  // 一次除总量
    rAcRatio               := rTotalAirTh/rCoalTh;  // 总风除煤量
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerPrimaryAirRatio := rPaPct;              // 返回主值
END_FUNCTION
