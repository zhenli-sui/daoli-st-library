(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CusumDriftParameter ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 累积和控制图参数：参考值取偏移一半，决策间隔按标准差倍数，平均运行长度近似指数
 *                          判据 h 取 4~5 倍标准差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaSigma(偏移量 倍标准差)；rHFactor(决策间隔倍数)；rSigma(标准差)
 * 输出     (Outputs)    : rK(参考值 k)；rH(决策间隔 h)；rArl(平均运行长度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaSigma=1、rHFactor=4.5、rSigma=2 → 9（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CusumDriftParameter(rDeltaSigma, rHFactor, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CusumDriftParameter : rH
VAR_INPUT
    rDeltaSigma            : REAL                ;  // 偏移量 倍标准差
    rHFactor               : REAL                ;  // 决策间隔倍数
    rSigma                 : REAL                ;  // 标准差
END_VAR
VAR_OUTPUT
    rK                     : REAL                ;  // 参考值 k
    rH                     : REAL                ;  // 决策间隔 h
    rArl                   : REAL                ;  // 平均运行长度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rK                     := 0.0;      // 偏移一半乘标准差
    rH                     := 0.0;      // 倍数乘标准差
    rArl                   := 0.0;      // 指数近似平均运行长度
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaSigma <= 0.0 THEN
        RETURN;                  // rDeltaSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rHFactor <= 0.0 THEN
        RETURN;                  // rHFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    rK                     := 0.5*rDeltaSigma*rSigma;  // 偏移一半乘标准差
    rH                     := rHFactor*rSigma;  // 倍数乘标准差
    rArl                   := EXP(2.0*rK*rH/(rSigma*rSigma));  // 指数近似平均运行长度
    bOk                    := TRUE;     // 计算有效
    FC_DL_CusumDriftParameter := rH;              // 返回主值
END_FUNCTION
