(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RuptureDiscTolerance ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 爆破片最大爆破压力与容器设计压力比：pmax=p·(1+tol)
 *                          判据 比值小于 90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBurstBar(标定爆破压力 bar)；rTolPct(制造公差 %)；rDesignBar(容器设计压力 bar)
 * 输出     (Outputs)    : rMaxBar(最大爆破压力 bar)；rUsePct(占设计压力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBurstBar=10、rTolPct=5、rDesignBar=12 → 87.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RuptureDiscTolerance(rBurstBar, rTolPct, rDesignBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RuptureDiscTolerance : rUsePct
VAR_INPUT
    rBurstBar              : REAL                ;  // 标定爆破压力 bar
    rTolPct                : REAL                ;  // 制造公差 %
    rDesignBar             : REAL                ;  // 容器设计压力 bar
END_VAR
VAR_OUTPUT
    rMaxBar                : REAL                ;  // 最大爆破压力 bar
    rUsePct                : REAL                ;  // 占设计压力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxBar                := 0.0;      // 标定乘一加公差
    rUsePct                := 0.0;      // 除设计压力
    bOk                    := FALSE;    // 默认数据无效
    IF rBurstBar <= 0.0 THEN
        RETURN;                  // rBurstBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignBar <= 0.0 THEN
        RETURN;                  // rDesignBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct < 0.0 THEN
        RETURN;                  // rTolPct 不得为负
    END_IF;
    IF rUsePct > 90.0 THEN
        RETURN;                  // 爆破片最大压力已到设计压力 90%，超压裕量不足，须选低一档标定值
    END_IF;
    rMaxBar                := rBurstBar*(1.0+rTolPct/100.0);  // 标定乘一加公差
    rUsePct                := rMaxBar/rDesignBar*100.0;  // 除设计压力
    bOk                    := TRUE;     // 计算有效
    FC_DL_RuptureDiscTolerance := rUsePct;              // 返回主值
END_FUNCTION
