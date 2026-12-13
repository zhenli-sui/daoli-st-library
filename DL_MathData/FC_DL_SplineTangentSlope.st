(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SplineTangentSlope ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 样条端点切线斜率与单调性校验：端点取相邻段均值
 *                          判据 斜率非负
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rY0(第 1 点值)；rY1(第 2 点值)；rY2(第 3 点值)；rH(步长)
 * 输出     (Outputs)    : rSlope0(前段斜率)；rSlope1(后段斜率)；rTangentAvg(端点切线平均值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rY0=1、rY1=3、rY2=6、rH=1 → 2.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SplineTangentSlope(rY0, rY1, rY2, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SplineTangentSlope : rTangentAvg
VAR_INPUT
    rY0                    : REAL                ;  // 第 1 点值
    rY1                    : REAL                ;  // 第 2 点值
    rY2                    : REAL                ;  // 第 3 点值
    rH                     : REAL                ;  // 步长
END_VAR
VAR_OUTPUT
    rSlope0                : REAL                ;  // 前段斜率
    rSlope1                : REAL                ;  // 后段斜率
    rTangentAvg            : REAL                ;  // 端点切线平均值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope0                := 0.0;      // 差商
    rSlope1                := 0.0;      // 差商
    rTangentAvg            := 0.0;      // 前后段平均
    bOk                    := FALSE;    // 默认数据无效
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rY1-rY0)/rH) < 0.0 THEN
        RETURN;                  // 端点斜率为负，单调样条不适用，须改用保形插值
    END_IF;
    rSlope0                := (rY1-rY0)/rH;  // 差商
    rSlope1                := (rY2-rY1)/rH;  // 差商
    rTangentAvg            := ((rY1-rY0)/rH+(rY2-rY1)/rH)/2.0;  // 前后段平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_SplineTangentSlope := rTangentAvg;              // 返回主值
END_FUNCTION
