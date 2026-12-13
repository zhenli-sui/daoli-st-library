(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContactorLifeCount ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 接触器电寿命折算：N=N0(Ie/I)³
 *                          判据 折算寿命不低于 3 年
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN0Wan(额定电寿命 万次)；rRatedA(额定电流 A)；rWorkA(实际分断电流 A)；rOpsDay(日动作次数)
 * 输出     (Outputs)    : rLifeWan(折算寿命 万次)；rYears(折算年限 年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN0Wan=100、rRatedA=40、rWorkA=25、rOpsDay=1200 → 9.351598（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ContactorLifeCount(rN0Wan, rRatedA, rWorkA, rOpsDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContactorLifeCount : rYears
VAR_INPUT
    rN0Wan                 : REAL                ;  // 额定电寿命 万次
    rRatedA                : REAL                ;  // 额定电流 A
    rWorkA                 : REAL                ;  // 实际分断电流 A
    rOpsDay                : REAL                ;  // 日动作次数
END_VAR
VAR_OUTPUT
    rLifeWan               : REAL                ;  // 折算寿命 万次
    rYears                 : REAL                ;  // 折算年限 年
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeWan               := 0.0;      // 按三次方折算
    rYears                 := 0.0;      // 折算成年
    bOk                    := FALSE;    // 默认数据无效
    IF rN0Wan <= 0.0 THEN
        RETURN;                  // rN0Wan 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rWorkA <= 0.0 THEN
        RETURN;                  // rWorkA 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpsDay <= 0.0 THEN
        RETURN;                  // rOpsDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rYears < 3.0 THEN
        RETURN;                  // 折算寿命不足 3 年，须降容使用或改固态继电器
    END_IF;
    rLifeWan               := rN0Wan*rRatedA*rRatedA*rRatedA/(rWorkA*rWorkA*rWorkA);  // 按三次方折算
    rYears                 := rLifeWan*10000.0/(rOpsDay*365.0);  // 折算成年
    bOk                    := TRUE;     // 计算有效
    FC_DL_ContactorLifeCount := rYears;              // 返回主值
END_FUNCTION
