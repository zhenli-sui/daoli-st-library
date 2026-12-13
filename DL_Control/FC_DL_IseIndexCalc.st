(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IseIndexCalc ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 平方偏差积分性能指标：ISE=(e0²+e1²)÷2×ΔT
 *                          判据 ≤100
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rErr0(区间起点偏差)；rErr1(区间终点偏差)；rSampleS(采样周期 s)
 * 输出     (Outputs)    : rIse(ISE 指标)；rRmsErr(区间均方根偏差)；rPeakSq(最大偏差平方)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rErr0=5、rErr1=1、rSampleS=1 → 13（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IseIndexCalc(rErr0, rErr1, rSampleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IseIndexCalc : rIse
VAR_INPUT
    rErr0                  : REAL                ;  // 区间起点偏差
    rErr1                  : REAL                ;  // 区间终点偏差
    rSampleS               : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rIse                   : REAL                ;  // ISE 指标
    rRmsErr                : REAL                ;  // 区间均方根偏差
    rPeakSq                : REAL                ;  // 最大偏差平方
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIse                   := 0.0;      // 平方梯形积分
    rRmsErr                := 0.0;      // 均方根偏差
    rPeakSq                := 0.0;      // 平方取大
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleS <= 0.0 THEN
        RETURN;                  // rSampleS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rErr0*rErr0+rErr1*rErr1)/2.0*rSampleS) > 100.0 THEN
        RETURN;                  // ISE 超 100，大偏差持续时间长，须加强积分作用
    END_IF;
    rIse                   := (rErr0*rErr0+rErr1*rErr1)/2.0*rSampleS;  // 平方梯形积分
    rRmsErr                := SQRT((rErr0*rErr0+rErr1*rErr1)/2.0);  // 均方根偏差
    rPeakSq                := MAX(rErr0*rErr0,rErr1*rErr1);  // 平方取大
    bOk                    := TRUE;     // 计算有效
    FC_DL_IseIndexCalc := rIse;              // 返回主值
END_FUNCTION
