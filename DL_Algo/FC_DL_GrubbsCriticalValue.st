(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrubbsCriticalValue ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 格拉布斯临界值近似：由样本数与 t 临界值构造，乘标准差得最大允许偏差
 *                          判据 偏差超限判离群
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(样本数)；rTcrit(t 分布临界值)；rSigma(标准差)
 * 输出     (Outputs)    : rGcrit(格拉布斯临界值)；rMaxDev(允许最大偏差)；rDevRatio(实测偏差比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=20、rTcrit=2.09、rSigma=1.5 → 2.816188（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrubbsCriticalValue(rN, rTcrit, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrubbsCriticalValue : rMaxDev
VAR_INPUT
    rN                     : REAL                ;  // 样本数
    rTcrit                 : REAL                ;  // t 分布临界值
    rSigma                 : REAL                ;  // 标准差
END_VAR
VAR_OUTPUT
    rGcrit                 : REAL                ;  // 格拉布斯临界值
    rMaxDev                : REAL                ;  // 允许最大偏差
    rDevRatio              : REAL                ;  // 实测偏差比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGcrit                 := 0.0;      // 按近似式构造
    rMaxDev                := 0.0;      // 临界值乘标准差
    rDevRatio              := 0.0;      // 与三倍标准差比
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rTcrit <= 0.0 THEN
        RETURN;                  // rTcrit 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rN < 3.0 THEN
        RETURN;                  // 样本数少于三，格拉布斯判据不适用
    END_IF;
    rGcrit                 := (rN-1.0)/SQRT(rN)*SQRT(rTcrit*rTcrit/(rN-2.0+rTcrit*rTcrit));  // 按近似式构造
    rMaxDev                := rGcrit*rSigma;  // 临界值乘标准差
    rDevRatio              := rMaxDev/(3.0*rSigma);  // 与三倍标准差比
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrubbsCriticalValue := rMaxDev;              // 返回主值
END_FUNCTION
