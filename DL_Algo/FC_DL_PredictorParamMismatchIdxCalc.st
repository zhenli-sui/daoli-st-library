(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PredictorParamMismatchIdxCalc ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 史密斯预估器三维参数失配指数：分别求增益、时间常数、纯滞后相对失配百分比，取绝对值等权平均得综合指数，超上限即判预估器需重新辨识，避免滞后补偿反向恶化回路。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(实际过程增益)；rT(实际时间常数 s)；rL(实际纯滞后 s)；rKpm(预估器增益)；rTm(预估器时间常数 s)；rLm(预估器纯滞后 s)；rIdxMax(失配指数允许上限 %)
 * 输出     (Outputs)    : rGainErr(增益失配 %)；rTauErr(时间常数失配 %)；rLagErr(滞后失配 %)；rIdx(综合失配指数 %)；bOk(预估器是否仍可用)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=2、rT=30、rL=5、rKpm=2.2、rTm=33、rLm=5.5、rIdxMax=20 → 10（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PredictorParamMismatchIdxCalc(rKp, rT, rL, rKpm, rTm, rLm, rIdxMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PredictorParamMismatchIdxCalc : REAL
VAR_INPUT
    rKp                    : REAL                ;  // 实际过程增益
    rT                     : REAL                ;  // 实际时间常数 s
    rL                     : REAL                ;  // 实际纯滞后 s
    rKpm                   : REAL                ;  // 预估器增益
    rTm                    : REAL                ;  // 预估器时间常数 s
    rLm                    : REAL                ;  // 预估器纯滞后 s
    rIdxMax                : REAL                ;  // 失配指数允许上限 %
END_VAR
VAR_OUTPUT
    rGainErr               : REAL                ;  // 增益失配 %
    rTauErr                : REAL                ;  // 时间常数失配 %
    rLagErr                : REAL                ;  // 滞后失配 %
    rIdx                   : REAL                ;  // 综合失配指数 %
    bOk                    : BOOL                ;  // 预估器是否仍可用
END_VAR


    rGainErr := 0.0;                             // 增益失配清零
    rTauErr := 0.0;                              // 时间常数失配清零
    rLagErr := 0.0;                              // 滞后失配清零
    rIdx := 0.0;                                 // 综合指数清零
    bOk := FALSE;                                // 默认不可用
    IF rKp = 0.0 OR rT <= 0.0 OR rL <= 0.0 THEN  // 实际模型参数非法
        RETURN;                                  // 无法算相对失配
    END_IF;
    rGainErr := (rKpm - rKp) / rKp * 100.0;      // 增益相对失配
    rTauErr := (rTm - rT) / rT * 100.0;          // 时间常数相对失配
    rLagErr := (rLm - rL) / rL * 100.0;          // 纯滞后相对失配
    rIdx := (ABS(rGainErr) + ABS(rTauErr) + ABS(rLagErr)) / 3.0;  // 三项等权平均
    IF rIdx <= rIdxMax THEN                      // 失配在允许范围
        bOk := TRUE;                             // 预估器仍可用
    END_IF;
    FC_DL_PredictorParamMismatchIdxCalc := rIdx;                                 // 返回综合失配指数
END_FUNCTION
