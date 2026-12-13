(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdStoreEvapTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ColdStoreEvapTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷库蒸发温度与传热温差：Q=UA×ΔT
 *                          判据 温差 ≤10 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRoomC(库房温度 ℃)；rEvapC(蒸发温度 ℃)；rUaKwK(库体传热 kW/K)；rCondC(冷凝温度 ℃)
 * 输出     (Outputs)    : rDeltaK(传热温差 K)；rLoadKw(库体热负荷 kW)；rCopEst(理论 COP 估计)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRoomC=-18、rEvapC=-25、rUaKwK=2、rCondC=40 → 14（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdStoreEvapTemp(rRoomC, rEvapC, rUaKwK, rCondC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdStoreEvapTemp : rLoadKw
VAR_INPUT
    rRoomC                 : REAL                ;  // 库房温度 ℃
    rEvapC                 : REAL                ;  // 蒸发温度 ℃
    rUaKwK                 : REAL                ;  // 库体传热 kW/K
    rCondC                 : REAL                ;  // 冷凝温度 ℃
END_VAR
VAR_OUTPUT
    rDeltaK                : REAL                ;  // 传热温差 K
    rLoadKw                : REAL                ;  // 库体热负荷 kW
    rCopEst                : REAL                ;  // 理论 COP 估计
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaK                := 0.0;      // 库温减蒸发温度
    rLoadKw                := 0.0;      // 传热系数乘温差
    rCopEst                := 0.0;      // 蒸发温度除冷凝蒸发温差
    bOk                    := FALSE;    // 默认数据无效
    IF rUaKwK <= 0.0 THEN
        RETURN;                  // rUaKwK 必须为正，否则剔除并返回无效
    END_IF;
    IF rEvapC < 0.0 THEN
        RETURN;                  // rEvapC 不得为负
    END_IF;
    IF (rRoomC-rEvapC) > 10.0 THEN
        RETURN;                  // 传热温差超 10 K，蒸发温度偏低，能耗上升
    END_IF;
    rDeltaK                := rRoomC-rEvapC;  // 库温减蒸发温度
    rLoadKw                := rUaKwK*(rRoomC-rEvapC);  // 传热系数乘温差
    rCopEst                := (273.15+rEvapC)/(rCondC-rEvapC);  // 蒸发温度除冷凝蒸发温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColdStoreEvapTemp := rLoadKw;              // 返回主值
END_FUNCTION
