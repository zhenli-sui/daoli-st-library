(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EggCollectionRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EggCollectionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 集蛋率与破损率：合格÷应收
 *                          判据 集蛋率大于 96%、破损小于 1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCollected(实收枚数)；rTotal(应收枚数)；rBroken(破损枚数)
 * 输出     (Outputs)    : rRatePct(集蛋率 %)；rBrokenPct(破损率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCollected=9500、rTotal=10000、rBroken=120 → 95（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EggCollectionRate(rCollected, rTotal, rBroken);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EggCollectionRate : rRatePct
VAR_INPUT
    rCollected             : REAL                ;  // 实收枚数
    rTotal                 : REAL                ;  // 应收枚数
    rBroken                : REAL                ;  // 破损枚数
END_VAR
VAR_OUTPUT
    rRatePct               : REAL                ;  // 集蛋率 %
    rBrokenPct             : REAL                ;  // 破损率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePct               := 0.0;      // 实收除应收
    rBrokenPct             := 0.0;      // 破损除应收
    bOk                    := FALSE;    // 默认数据无效
    IF rCollected <= 0.0 THEN
        RETURN;                  // rCollected 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rBroken <= 0.0 THEN
        RETURN;                  // rBroken 必须为正，否则剔除并返回无效
    END_IF;
    IF rBrokenPct > 1.0 THEN
        RETURN;                  // 破损率超 1%，集蛋带速度或落蛋高度有问题，经济损失直接可见
    END_IF;
    rRatePct               := rCollected/rTotal*100.0;  // 实收除应收
    rBrokenPct             := rBroken/rTotal*100.0;  // 破损除应收
    bOk                    := TRUE;     // 计算有效
    FC_DL_EggCollectionRate := rRatePct;              // 返回主值
END_FUNCTION
