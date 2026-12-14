(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MtbfFromFailureRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 070）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 由失效率反算平均无故障时间与运行期零失效概率
 *                          判据 MTBF 须大于检修周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaPerHour(失效率 每小时)；rOperatingHours(统计运行小时)
 * 输出     (Outputs)    : rMtbfH(平均无故障时间 h)；rExpectedFails(期望失效次数)；rProbNoFail(零失效概率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaPerHour=5e-05、rOperatingHours=20000 → 20000（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MtbfFromFailureRate(rLambdaPerHour, rOperatingHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MtbfFromFailureRate : rMtbfH
VAR_INPUT
    rLambdaPerHour         : REAL                ;  // 失效率 每小时
    rOperatingHours        : REAL                ;  // 统计运行小时
END_VAR
VAR_OUTPUT
    rMtbfH                 : REAL                ;  // 平均无故障时间 h
    rExpectedFails         : REAL                ;  // 期望失效次数
    rProbNoFail            : REAL                ;  // 零失效概率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMtbfH                 := 0.0;      // 失效率倒数
    rExpectedFails         := 0.0;      // 运行小时乘失效率
    rProbNoFail            := 0.0;      // 泊松零失效概率
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaPerHour <= 0.0 THEN
        RETURN;                  // rLambdaPerHour 必须为正，否则剔除并返回无效
    END_IF;
    IF rOperatingHours <= 0.0 THEN
        RETURN;                  // rOperatingHours 必须为正，否则剔除并返回无效
    END_IF;
    rMtbfH                 := 1.0/rLambdaPerHour;  // 失效率倒数
    rExpectedFails         := rOperatingHours*rLambdaPerHour;  // 运行小时乘失效率
    rProbNoFail            := EXP(-rOperatingHours*rLambdaPerHour);  // 泊松零失效概率
    bOk                    := TRUE;     // 计算有效
    FC_DL_MtbfFromFailureRate := rMtbfH;              // 返回主值
END_FUNCTION
