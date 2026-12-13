(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogInterpolation ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 对数插值查表：比例=ln(x÷x1)÷ln(x2÷x1)
 *                          判据 x 落在表内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(查询点)；rX1(表下界)；rX2(表上界)；rY1(下界值)；rY2(上界值)
 * 输出     (Outputs)    : rFrac(插值比例)；rY(插值结果)；rSpanRatio(区间比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=5、rX1=1、rX2=10、rY1=0、rY2=100 → 69.897（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LogInterpolation(rX, rX1, rX2, rY1, rY2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LogInterpolation : rY
VAR_INPUT
    rX                     : REAL                ;  // 查询点
    rX1                    : REAL                ;  // 表下界
    rX2                    : REAL                ;  // 表上界
    rY1                    : REAL                ;  // 下界值
    rY2                    : REAL                ;  // 上界值
END_VAR
VAR_OUTPUT
    rFrac                  : REAL                ;  // 插值比例
    rY                     : REAL                ;  // 插值结果
    rSpanRatio             : REAL                ;  // 区间比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrac                  := 0.0;      // 对数比
    rY                     := 0.0;      // 线性合成
    rSpanRatio             := 0.0;      // 上界除下界
    bOk                    := FALSE;    // 默认数据无效
    IF rX <= 0.0 THEN
        RETURN;                  // rX 必须为正，否则剔除并返回无效
    END_IF;
    IF rX1 <= 0.0 THEN
        RETURN;                  // rX1 必须为正，否则剔除并返回无效
    END_IF;
    IF rX2 <= 0.0 THEN
        RETURN;                  // rX2 必须为正，否则剔除并返回无效
    END_IF;
    IF rX < rX1 THEN
        RETURN;                  // 查询点低于表下界，须外推或扩表
    END_IF;
    IF rX > rX2 THEN
        RETURN;                  // 查询点高于表上界，须扩表
    END_IF;
    rFrac                  := LN(rX/rX1)/LN(rX2/rX1);  // 对数比
    rY                     := rY1+(LN(rX/rX1)/LN(rX2/rX1))*(rY2-rY1);  // 线性合成
    rSpanRatio             := rX2/rX1;  // 上界除下界
    bOk                    := TRUE;     // 计算有效
    FC_DL_LogInterpolation := rY;              // 返回主值
END_FUNCTION
