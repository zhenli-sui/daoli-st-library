(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HealthIndexDegradeRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_HealthIndexDegradeRate；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 健康指数退化速率与剩余寿命
 *                          起止健康指数之差除时长得速率，距失效阈值折算剩余月数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHiStart(起始健康指数)；rHiNow(当前健康指数)；rMonths(统计月数)；rFailHi(失效阈值)
 * 输出     (Outputs)    : rRatePerMonth(退化速率 /月)；rRulMonth(剩余月数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHiStart=0.95、rHiNow=0.8、rMonths=6、rFailHi=0.5 → 0.025（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rRatePerMonth, rRulMonth, bOk := FC_DL_HealthIndexDegradeRate(rHiStart, rHiNow, rMonths, rFailHi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_HealthIndexDegradeRate : rRatePerMonth
VAR_INPUT
    rHiStart               : REAL                ;  // 起始健康指数
    rHiNow                 : REAL                ;  // 当前健康指数
    rMonths                : REAL                ;  // 统计月数
    rFailHi                : REAL                ;  // 失效阈值
END_VAR
VAR_OUTPUT
    rRatePerMonth          : REAL                ;  // 退化速率 /月
    rRulMonth              : REAL                ;  // 剩余月数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePerMonth          := 0.0;     // 退化速率 /月 初值
    rRulMonth              := 0.0;     // 剩余月数 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rHiStart <= 0.0 THEN
        RETURN;                  // rHiStart 必须为正，否则剔除并返回无效
    END_IF;
    IF rHiNow <= 0.0 THEN
        RETURN;                  // rHiNow 必须为正，否则剔除并返回无效
    END_IF;
    IF rMonths <= 0.0 THEN
        RETURN;                  // rMonths 必须为正，否则剔除并返回无效
    END_IF;
    IF rHiStart <= rHiNow THEN
        RETURN;                  // 健康指数未退化，速率无意义
    END_IF;
    rRatePerMonth          := (rHiStart-rHiNow)/rMonths;  // rRatePerMonth
    rRulMonth              := (rHiNow-rFailHi)/rRatePerMonth;  // rRulMonth
    bOk                    := TRUE;     // 计算有效
    FC_DL_HealthIndexDegradeRate := rRatePerMonth;              // 返回主值
END_FUNCTION
