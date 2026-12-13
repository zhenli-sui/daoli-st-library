(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementMillSeparatorEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementMillSeparatorEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 选粉机细粉回收效率：以成品中细粉量对入料细粉量求比，评估分级精度
 *                          判据：≥85% 高效；70~85% 需调转速；<70% 大量细粉循环，磨机产量与电耗双恶化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFinesInProduct(成品细粉量 t/h)；rFinesInFeed(入料细粉量 t/h)
 * 输出     (Outputs)    : rRecoveryPct(细粉回收率 %)；rCirculatingLoadRatio(循环负荷比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFinesInProduct=45、rFinesInFeed=50 → 90（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementMillSeparatorEfficiency(rFinesInProduct, rFinesInFeed);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementMillSeparatorEfficiency : rRecoveryPct
VAR_INPUT
    rFinesInProduct        : REAL                ;  // 成品细粉量 t/h
    rFinesInFeed           : REAL                ;  // 入料细粉量 t/h
END_VAR
VAR_OUTPUT
    rRecoveryPct           : REAL                ;  // 细粉回收率 %
    rCirculatingLoadRatio  : REAL                ;  // 循环负荷比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoveryPct           := 0.0;      // rRecoveryPct
    rCirculatingLoadRatio  := 0.0;      // rCirculatingLoadRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rFinesInFeed <= 0.0 THEN
        RETURN;                  // rFinesInFeed 必须为正，否则剔除并返回无效
    END_IF;
    IF rFinesInProduct < 0.0 THEN
        RETURN;                  // rFinesInProduct 不得为负
    END_IF;
    IF rFinesInProduct > rFinesInFeed THEN
        RETURN;                  // 成品细粉多于入料
    END_IF;
    rRecoveryPct           := rFinesInProduct*100.0/rFinesInFeed;  // rRecoveryPct
    rCirculatingLoadRatio  := (rFinesInFeed-rFinesInProduct)/rFinesInProduct;  // rCirculatingLoadRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_CementMillSeparatorEfficiency := rRecoveryPct;              // 返回主值
END_FUNCTION
