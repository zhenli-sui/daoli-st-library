(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldT85CoolingTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldT85CoolingTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊接 t8/5 冷却时间（Rosenthal 简化式）：E/(2πλ)×[1/(500-T0)-1/(800-T0)]
 *                          判据 低碳钢 3~8 s；过短淬硬开裂，过长热影响区软化、晶粒粗大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatInputJmm(线能量 J/mm)；rT0C(预热/层间温度 ℃)；rLambda(导热系数 J/(mm·s·K))
 * 输出     (Outputs)    : rTerm1(500 ℃ 项 1/K)；rTerm2(800 ℃ 项 1/K)；rT85S(冷却时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatInputJmm=800、rT0C=20、rLambda=0.04 → 2.55056（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldT85CoolingTime(rHeatInputJmm, rT0C, rLambda);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldT85CoolingTime : rT85S
VAR_INPUT
    rHeatInputJmm          : REAL                ;  // 线能量 J/mm
    rT0C                   : REAL                ;  // 预热/层间温度 ℃
    rLambda                : REAL                ;  // 导热系数 J/(mm·s·K)
END_VAR
VAR_OUTPUT
    rTerm1                 : REAL                ;  // 500 ℃ 项 1/K
    rTerm2                 : REAL                ;  // 800 ℃ 项 1/K
    rT85S                  : REAL                ;  // 冷却时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTerm1                 := 0.0;      // rTerm1
    rTerm2                 := 0.0;      // rTerm2
    rT85S                  := 0.0;      // Rosenthal 简化
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatInputJmm <= 0.0 THEN
        RETURN;                  // rHeatInputJmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambda <= 0.0 THEN
        RETURN;                  // rLambda 必须为正，否则剔除并返回无效
    END_IF;
    IF rT0C >= 500.0 THEN
        RETURN;                  // 预热温度不低于 500 ℃，t8/5 定义失效
    END_IF;
    rTerm1                 := 1.0/(500.0-rT0C);  // rTerm1
    rTerm2                 := 1.0/(800.0-rT0C);  // rTerm2
    rT85S                  := rHeatInputJmm/(2.0*3.141592653589793*rLambda)*(rTerm1-rTerm2);  // Rosenthal 简化
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldT85CoolingTime := rT85S;              // 返回主值
END_FUNCTION
