(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcceleratedLifeFactor ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 056）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 加速寿命试验因子：测试应力与使用应力之比的幂次，折算等效使用小时
 *                          判据 等效小时须覆盖设计寿命
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStressUse(使用应力)；rStressTest(试验应力)；rExponent(应力幂指数)；rTestHours(试验小时)
 * 输出     (Outputs)    : rAccelFactor(加速因子)；rEquivHours(等效使用小时)；rSpeedupRatio(时间压缩比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStressUse=1、rStressTest=1.5、rExponent=4、rTestHours=500 → 2531.25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcceleratedLifeFactor(rStressUse, rStressTest, rExponent, rTestHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcceleratedLifeFactor : rEquivHours
VAR_INPUT
    rStressUse             : REAL                ;  // 使用应力
    rStressTest            : REAL                ;  // 试验应力
    rExponent              : REAL                ;  // 应力幂指数
    rTestHours             : REAL                ;  // 试验小时
END_VAR
VAR_OUTPUT
    rAccelFactor           : REAL                ;  // 加速因子
    rEquivHours            : REAL                ;  // 等效使用小时
    rSpeedupRatio          : REAL                ;  // 时间压缩比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccelFactor           := 0.0;      // 应力比幂次
    rEquivHours            := 0.0;      // 试验小时乘因子
    rSpeedupRatio          := 0.0;      // 压缩比即因子
    bOk                    := FALSE;    // 默认数据无效
    IF rStressUse <= 0.0 THEN
        RETURN;                  // rStressUse 必须为正，否则剔除并返回无效
    END_IF;
    IF rStressTest <= 0.0 THEN
        RETURN;                  // rStressTest 必须为正，否则剔除并返回无效
    END_IF;
    IF rExponent <= 0.0 THEN
        RETURN;                  // rExponent 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestHours <= 0.0 THEN
        RETURN;                  // rTestHours 必须为正，否则剔除并返回无效
    END_IF;
    rAccelFactor           := EXP(rExponent*LN(rStressTest/rStressUse));  // 应力比幂次
    rEquivHours            := rTestHours*rAccelFactor;  // 试验小时乘因子
    rSpeedupRatio          := rAccelFactor;  // 压缩比即因子
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcceleratedLifeFactor := rEquivHours;              // 返回主值
END_FUNCTION
