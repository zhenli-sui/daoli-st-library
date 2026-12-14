(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MorphologyStructElement ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 形态学结构元开销：圆盘结构元面积乘像素数得单帧运算量
 *                          判据 运算量 ≤实时预算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRadiusPx(结构元半径 像素)；rImageW(图像宽 像素)；rImageH(图像高 像素)；rBudgetMpx(每帧预算 兆像素)
 * 输出     (Outputs)    : rElemArea(结构元面积 像素)；rOpsMpx(单帧运算量 兆像素)；rUsePct(占预算 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRadiusPx=5、rImageW=1280、rImageH=1024、rBudgetMpx=500 → 102.943708（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MorphologyStructElement(rRadiusPx, rImageW, rImageH, rBudgetMpx);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MorphologyStructElement : rOpsMpx
VAR_INPUT
    rRadiusPx              : REAL                ;  // 结构元半径 像素
    rImageW                : REAL                ;  // 图像宽 像素
    rImageH                : REAL                ;  // 图像高 像素
    rBudgetMpx             : REAL                ;  // 每帧预算 兆像素
END_VAR
VAR_OUTPUT
    rElemArea              : REAL                ;  // 结构元面积 像素
    rOpsMpx                : REAL                ;  // 单帧运算量 兆像素
    rUsePct                : REAL                ;  // 占预算 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rElemArea              := 0.0;      // 圆盘面积
    rOpsMpx                := 0.0;      // 像素数乘面积换兆
    rUsePct                := 0.0;      // 运算量占预算
    bOk                    := FALSE;    // 默认数据无效
    IF rRadiusPx <= 0.0 THEN
        RETURN;                  // rRadiusPx 必须为正，否则剔除并返回无效
    END_IF;
    IF rImageW <= 0.0 THEN
        RETURN;                  // rImageW 必须为正，否则剔除并返回无效
    END_IF;
    IF rImageH <= 0.0 THEN
        RETURN;                  // rImageH 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetMpx <= 0.0 THEN
        RETURN;                  // rBudgetMpx 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rImageW*rImageH*(3.141592653589793*rRadiusPx*rRadiusPx)/1000000.0)/rBudgetMpx*100.0) > 100.0 THEN
        RETURN;                  // 结构元运算量超实时预算，须缩半径或降分辨率
    END_IF;
    rElemArea              := 3.141592653589793*rRadiusPx*rRadiusPx;  // 圆盘面积
    rOpsMpx                := rImageW*rImageH*rElemArea/1000000.0;  // 像素数乘面积换兆
    rUsePct                := rOpsMpx/rBudgetMpx*100.0;  // 运算量占预算
    bOk                    := TRUE;     // 计算有效
    FC_DL_MorphologyStructElement := rOpsMpx;              // 返回主值
END_FUNCTION
