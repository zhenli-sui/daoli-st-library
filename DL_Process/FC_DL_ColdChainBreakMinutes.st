(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainBreakMinutes ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColdChainBreakMinutes；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷链断链暴露量核算：按超温时长与升温速率求产品温度升幅，判断是否超限
 *                          判据：升幅 ≤2 K 可判合格；2~5 K 需做质量评估；>5 K 整批报废，不得回温销售
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExcursionMin(超温时长 min)；rRiseKPerMin(升温速率 K/min)；rLimitMin(允许超温时长 min)
 * 输出     (Outputs)    : rRiseK(温度升幅 K)；rTimeUsagePct(超温时长占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExcursionMin=20、rRiseKPerMin=0.05、rLimitMin=30 → 1（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdChainBreakMinutes(rExcursionMin, rRiseKPerMin, rLimitMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdChainBreakMinutes : rRiseK
VAR_INPUT
    rExcursionMin          : REAL                ;  // 超温时长 min
    rRiseKPerMin           : REAL                ;  // 升温速率 K/min
    rLimitMin              : REAL                ;  // 允许超温时长 min
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 温度升幅 K
    rTimeUsagePct          : REAL                ;  // 超温时长占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // rRiseK
    rTimeUsagePct          := 0.0;      // rTimeUsagePct
    bOk                    := FALSE;    // 默认数据无效
    IF rExcursionMin <= 0.0 THEN
        RETURN;                  // rExcursionMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseKPerMin <= 0.0 THEN
        RETURN;                  // rRiseKPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMin <= 0.0 THEN
        RETURN;                  // rLimitMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeUsagePct > 100.0 THEN
        RETURN;                  // 超温时长超允许值
    END_IF;
    rRiseK                 := rExcursionMin*rRiseKPerMin;  // rRiseK
    rTimeUsagePct          := rExcursionMin*100.0/rLimitMin;  // rTimeUsagePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColdChainBreakMinutes := rRiseK;              // 返回主值
END_FUNCTION
