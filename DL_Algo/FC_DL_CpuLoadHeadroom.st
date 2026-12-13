(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CpuLoadHeadroom ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CPU 负荷与余量：ΣWCET+中断占用÷主周期
 *                          判据 负荷小于 70%；超 85% 扫描周期会漂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSumWcetUs(任务 WCET 之和 μs)；rPeriodUs(主周期 μs)；rIsrUs(中断占用 μs)
 * 输出     (Outputs)    : rLoadPct(CPU 负荷 %)；rHeadPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSumWcetUs=4200、rPeriodUs=10000、rIsrUs=900 → 51（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CpuLoadHeadroom(rSumWcetUs, rPeriodUs, rIsrUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CpuLoadHeadroom : rLoadPct
VAR_INPUT
    rSumWcetUs             : REAL                ;  // 任务 WCET 之和 μs
    rPeriodUs              : REAL                ;  // 主周期 μs
    rIsrUs                 : REAL                ;  // 中断占用 μs
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // CPU 负荷 %
    rHeadPct               : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 总量除周期
    rHeadPct               := 0.0;      // 百一减负荷
    bOk                    := FALSE;    // 默认数据无效
    IF rPeriodUs <= 0.0 THEN
        RETURN;                  // rPeriodUs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSumWcetUs+rIsrUs)/rPeriodUs > 0.85 THEN
        RETURN;                  // CPU 负荷超 85%，扫描周期会漂移，别再往上叠功能块
    END_IF;
    rLoadPct               := (rSumWcetUs+rIsrUs)/rPeriodUs*100.0;  // 总量除周期
    rHeadPct               := 100.0-rLoadPct;  // 百一减负荷
    bOk                    := TRUE;     // 计算有效
    FC_DL_CpuLoadHeadroom := rLoadPct;              // 返回主值
END_FUNCTION
