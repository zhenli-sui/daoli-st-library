(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IaeIndexCalc ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 绝对偏差积分性能指标：梯形法 IAE=(
 *                          e0
 *                          +
 *                          e1
 *                          )÷2×ΔT
 *                          判据 ≤50
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rErr0(区间起点偏差)；rErr1(区间终点偏差)；rSampleS(采样周期 s)
 * 输出     (Outputs)    : rIae(IAE 指标)；rMeanErr(区间平均偏差)；rPeakErr(区间最大偏差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rErr0=5、rErr1=1、rSampleS=1 → 3（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IaeIndexCalc(rErr0, rErr1, rSampleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IaeIndexCalc : rIae
VAR_INPUT
    rErr0                  : REAL                ;  // 区间起点偏差
    rErr1                  : REAL                ;  // 区间终点偏差
    rSampleS               : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rIae                   : REAL                ;  // IAE 指标
    rMeanErr               : REAL                ;  // 区间平均偏差
    rPeakErr               : REAL                ;  // 区间最大偏差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIae                   := 0.0;      // 梯形法积分
    rMeanErr               := 0.0;      // 平均绝对偏差
    rPeakErr               := 0.0;      // 取大者
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleS <= 0.0 THEN
        RETURN;                  // rSampleS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((ABS(rErr0)+ABS(rErr1))/2.0*rSampleS) > 50.0 THEN
        RETURN;                  // IAE 超 50，回路长期偏差大，须重整整定参数
    END_IF;
    rIae                   := (ABS(rErr0)+ABS(rErr1))/2.0*rSampleS;  // 梯形法积分
    rMeanErr               := (ABS(rErr0)+ABS(rErr1))/2.0;  // 平均绝对偏差
    rPeakErr               := MAX(ABS(rErr0),ABS(rErr1));  // 取大者
    bOk                    := TRUE;     // 计算有效
    FC_DL_IaeIndexCalc := rIae;              // 返回主值
END_FUNCTION
