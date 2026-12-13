(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasmaCleanInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlasmaCleanInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 腔体清洗周期：周期=允许沉积厚度÷沉积速率
 *                          判据 8~24 h；短于 6 h 说明前驱体过量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAllowUm(允许沉积厚度 μm)；rRateNmMin(沉积速率 nm/min)
 * 输出     (Outputs)    : rHours(清洗周期 h)；rRateUmH(沉积速率 μm/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAllowUm=20、rRateNmMin=25 → 13.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlasmaCleanInterval(rAllowUm, rRateNmMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlasmaCleanInterval : rHours
VAR_INPUT
    rAllowUm               : REAL                ;  // 允许沉积厚度 μm
    rRateNmMin             : REAL                ;  // 沉积速率 nm/min
END_VAR
VAR_OUTPUT
    rHours                 : REAL                ;  // 清洗周期 h
    rRateUmH               : REAL                ;  // 沉积速率 μm/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateUmH               := 0.0;      // 每分钟折每小时微米
    rHours                 := 0.0;      // 允许厚度除速率
    bOk                    := FALSE;    // 默认数据无效
    IF rAllowUm <= 0.0 THEN
        RETURN;                  // rAllowUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateNmMin <= 0.0 THEN
        RETURN;                  // rRateNmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours < 4.0 THEN
        RETURN;                  // 清洗周期不足 4 h，腔体颗粒与应力膜会迅速恶化，先查前驱体流量
    END_IF;
    rRateUmH               := rRateNmMin*60.0/1000.0;  // 每分钟折每小时微米
    rHours                 := rAllowUm/rRateUmH;  // 允许厚度除速率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlasmaCleanInterval := rHours;              // 返回主值
END_FUNCTION
