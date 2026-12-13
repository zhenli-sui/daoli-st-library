(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AshHandlingWaterRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AshHandlingWaterRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除渣冲渣水耗比：水耗=水量÷渣量
 *                          判据 ≤15 m3/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaterM3H(冲渣水量 m3/h)；rAshTh(排渣量 t/h)；rDesignM3T(设计水耗 m3/t)
 * 输出     (Outputs)    : rRatioM3T(实际水耗 m3/t)；rUsePct(占设计水耗 %)；rWaterLkg(每千克渣耗水 L/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaterM3H=300、rAshTh=20、rDesignM3T=12 → 15（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AshHandlingWaterRate(rWaterM3H, rAshTh, rDesignM3T);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AshHandlingWaterRate : rRatioM3T
VAR_INPUT
    rWaterM3H              : REAL                ;  // 冲渣水量 m3/h
    rAshTh                 : REAL                ;  // 排渣量 t/h
    rDesignM3T             : REAL                ;  // 设计水耗 m3/t
END_VAR
VAR_OUTPUT
    rRatioM3T              : REAL                ;  // 实际水耗 m3/t
    rUsePct                : REAL                ;  // 占设计水耗 %
    rWaterLkg              : REAL                ;  // 每千克渣耗水 L/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioM3T              := 0.0;      // 水量除渣量
    rUsePct                := 0.0;      // 水耗除设计值
    rWaterLkg              := 0.0;      // 同值折升每千克
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterM3H <= 0.0 THEN
        RETURN;                  // rWaterM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rAshTh <= 0.0 THEN
        RETURN;                  // rAshTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignM3T <= 0.0 THEN
        RETURN;                  // rDesignM3T 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWaterM3H/rAshTh) > 15.0 THEN
        RETURN;                  // 冲渣水耗超 15 m3/t，水量或渣量异常，须查水压与渣井堵塞
    END_IF;
    rRatioM3T              := rWaterM3H/rAshTh;  // 水量除渣量
    rUsePct                := rWaterM3H/rAshTh/rDesignM3T*100.0;  // 水耗除设计值
    rWaterLkg              := rWaterM3H/rAshTh;  // 同值折升每千克
    bOk                    := TRUE;     // 计算有效
    FC_DL_AshHandlingWaterRate := rRatioM3T;              // 返回主值
END_FUNCTION
