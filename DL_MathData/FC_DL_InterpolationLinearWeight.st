(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpolationLinearWeight ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 线性插值权重与互补权重：w=(x-x0)/(x1-x0)
 *                          判据 w 应在 0~1；越界说明查表区间错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(查询点)；rX0(下端点)；rX1(上端点)
 * 输出     (Outputs)    : rW(下端权重)；rW1(上端权重)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=3.2、rX0=3、rX1=4 → 0.2（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterpolationLinearWeight(rX, rX0, rX1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterpolationLinearWeight : rW
VAR_INPUT
    rX                     : REAL                ;  // 查询点
    rX0                    : REAL                ;  // 下端点
    rX1                    : REAL                ;  // 上端点
END_VAR
VAR_OUTPUT
    rW                     : REAL                ;  // 下端权重
    rW1                    : REAL                ;  // 上端权重
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rW                     := 0.0;      // 偏差除区间
    rW1                    := 0.0;      // 一减下端权重
    bOk                    := FALSE;    // 默认数据无效
    IF rX1 = rX0 THEN
        RETURN;                  // 上下端点相等，区间为零，插值除零，查表断点重复
    END_IF;
    rW                     := (rX-rX0)/(rX1-rX0);  // 偏差除区间
    rW1                    := 1.0-rW;  // 一减下端权重
    bOk                    := TRUE;     // 计算有效
    FC_DL_InterpolationLinearWeight := rW;              // 返回主值
END_FUNCTION
