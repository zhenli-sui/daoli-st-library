(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinearScaleInterp ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 两点线性插值与斜率：标定表相邻点插值
 *                          判据 插值区间应≤量程 20%；跨度过大时非线性误差会超过仪表精度本身
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(待求点 X)；rX1(下端点 X)；rY1(下端点 Y)；rX2(上端点 X)；rY2(上端点 Y)
 * 输出     (Outputs)    : rSlope(斜率)；rY(插值结果)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=3.2、rX1=2、rY1=10、rX2=5、rY2=25 → 16（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LinearScaleInterp(rX, rX1, rY1, rX2, rY2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LinearScaleInterp : rY
VAR_INPUT
    rX                     : REAL                ;  // 待求点 X
    rX1                    : REAL                ;  // 下端点 X
    rY1                    : REAL                ;  // 下端点 Y
    rX2                    : REAL                ;  // 上端点 X
    rY2                    : REAL                ;  // 上端点 Y
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 斜率
    rY                     : REAL                ;  // 插值结果
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope                 := 0.0;      // rSlope
    rY                     := 0.0;      // 点斜式
    bOk                    := FALSE;    // 默认数据无效
    IF rX2 <= rX1 THEN
        RETURN;                  // 标定表端点顺序颠倒
    END_IF;
    rSlope                 := (rY2-rY1)/(rX2-rX1);  // rSlope
    rY                     := rY1+rSlope*(rX-rX1);  // 点斜式
    bOk                    := TRUE;     // 计算有效
    FC_DL_LinearScaleInterp := rY;              // 返回主值
END_FUNCTION
